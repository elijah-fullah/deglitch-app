import 'dart:async';

import 'package:flutter/foundation.dart';

import '../model/de_glitch_server.dart';
import 'connection_intent_service.dart';
import 'connectivity_preferences_service.dart';
import 'gateway_catalogue_service.dart';
import 'gateway_server_selection_service.dart';
import 'network_profile_service.dart';
import 'wireguard_service.dart';

enum ServerRecommendationSource { measured, published, fallback }

class ServerRecommendation {
  const ServerRecommendation({
    required this.server,
    required this.source,
    required this.activity,
    this.score,
  });

  final DeGlitchServer server;
  final ServerRecommendationSource source;
  final String activity;

  /// Lower is better. Null when no server could be compared.
  final double? score;

  String get reason => switch (source) {
    ServerRecommendationSource.measured => 'Best server right now for $activity',
    ServerRecommendationSource.published =>
      'Best reported server health right now for $activity',
    ServerRecommendationSource.fallback =>
      'Suggested while the servers are being compared',
  };
}

/// The one live answer to "which server is best for me right now?".
///
/// Screens call [attach] while visible. The answer is refreshed every three
/// minutes and as soon as an activity or network profile changes.
class ServerRecommendationService {
  ServerRecommendationService._();

  static final ServerRecommendationService instance =
      ServerRecommendationService._();

  static const Duration _interval = Duration(minutes: 3);

  /// A new server must be this much better before the suggestion changes, so
  /// it does not flicker between two servers that are almost equal.
  static const double _clearlyBetter = 0.10;

  final ValueNotifier<ServerRecommendation?> current =
      ValueNotifier<ServerRecommendation?>(null);

  final GatewayServerSelectionService _selection =
      GatewayServerSelectionService();

  int _viewers = 0;
  bool _refreshing = false;
  bool _refreshAgain = false;
  DateTime? _updatedAt;
  Timer? _timer;
  StreamSubscription<void>? _preferenceSubscription;
  StreamSubscription<void>? _profileSubscription;

  /// What to show before the first comparison has finished.
  DeGlitchServer get serverOrDefault =>
      current.value?.server ??
      DeGlitchServerCatalogue.byId(DeGlitchServerCatalogue.defaultServerId);

  void attach() {
    _viewers++;
    if (_viewers > 1) return;
    _preferenceSubscription = ConnectivityPreferencesService.changes.listen(
      (_) => unawaited(refresh()),
    );
    _profileSubscription = NetworkProfileService.changes.listen(
      (_) => unawaited(refresh()),
    );
    _timer = Timer.periodic(_interval, (_) => unawaited(refresh()));
    final updatedAt = _updatedAt;
    if (updatedAt == null ||
        DateTime.now().difference(updatedAt) > const Duration(minutes: 1)) {
      unawaited(refresh());
    }
  }

  void detach() {
    if (_viewers == 0) return;
    _viewers--;
    if (_viewers > 0) return;
    _timer?.cancel();
    _timer = null;
    unawaited(_preferenceSubscription?.cancel());
    unawaited(_profileSubscription?.cancel());
    _preferenceSubscription = null;
    _profileSubscription = null;
  }

  Future<void> refresh() async {
    if (_refreshing) {
      _refreshAgain = true;
      return;
    }
    _refreshing = true;
    try {
      do {
        _refreshAgain = false;
        final intent = await ConnectionIntentService.instance.load();
        if (!await _refreshFromMeasurements(intent) &&
            !await _refreshFromPublishedHealth(intent)) {
          _useFallback(intent);
        }
        _updatedAt = DateTime.now();
      } while (_refreshAgain);
    } catch (error) {
      debugPrint('Server recommendation refresh failed: $error');
    } finally {
      _refreshing = false;
    }
  }

  /// Auto-connect shares its own comparison instead of measuring twice.
  bool offer(GatewaySelectionAssessment assessment) {
    if (assessment.rankings.isEmpty) return false;
    _propose(assessment.activity, ServerRecommendationSource.measured, {
      for (final item in assessment.rankings) item.server: item.score,
    });
    _updatedAt = DateTime.now();
    return true;
  }

  Future<bool> _refreshFromMeasurements(ConnectionIntent intent) async {
    if (kIsWeb) return false;
    try {
      final assessment = await _selection.assess(
        activity: intent.activity,
        preferLowLatency: intent.preferLowLatency,
        preferStability: intent.preferStability,
        // Opening a page must not trigger a Windows permission prompt.
        askNativeStatus: defaultTargetPlatform != TargetPlatform.windows,
      );
      return offer(assessment);
    } catch (error) {
      debugPrint('Servers could not be measured for a suggestion: $error');
      return false;
    }
  }

  Future<bool> _refreshFromPublishedHealth(ConnectionIntent intent) async {
    try {
      final catalogue = await GatewayCatalogueService()
          .loadPublished()
          .timeout(const Duration(seconds: 6));
      final scores = <DeGlitchServer, double>{};
      for (final entry in catalogue.endpoints) {
        final server = DeGlitchServerCatalogue.byEndpointId(entry.endpointId);
        if (server == null ||
            !entry.isRankable() ||
            GatewayServerSelectionService.failedRecently(server.id)) {
          continue;
        }
        scores[server] = GatewayServerSelectionService.score(
          activity: intent.activity,
          medianMs: entry.latencyMs!,
          p95Ms: entry.latencyMs! + entry.jitterMs!,
          variationMs: entry.jitterMs!,
          lossPercent: entry.packetLossPercent!,
          preferLowLatency: intent.preferLowLatency,
          preferStability: intent.preferStability,
        );
      }
      if (scores.isEmpty) return false;
      _propose(intent.activity, ServerRecommendationSource.published, scores);
      return true;
    } catch (error) {
      debugPrint('Published server health is unavailable: $error');
      return false;
    }
  }

  void _useFallback(ConnectionIntent intent) {
    final activeId = WireGuardService.instance.activeServerIdNotifier.value;
    final previous = current.value?.server.id;
    final id = [activeId, previous, DeGlitchServerCatalogue.defaultServerId]
        .whereType<String>()
        .firstWhere(
          (id) => !GatewayServerSelectionService.failedRecently(id),
          orElse: () => DeGlitchServerCatalogue.defaultServerId,
        );
    current.value = ServerRecommendation(
      server: DeGlitchServerCatalogue.byId(id),
      source: ServerRecommendationSource.fallback,
      activity: intent.activity,
    );
  }

  void _propose(
    String activity,
    ServerRecommendationSource source,
    Map<DeGlitchServer, double> scores,
  ) {
    var best = scores.entries.first;
    for (final entry in scores.entries) {
      if (entry.value < best.value) best = entry;
    }
    final shown = current.value;
    if (shown != null && shown.activity == activity && shown.source == source) {
      for (final entry in scores.entries) {
        if (entry.key.id == shown.server.id &&
            best.value > entry.value * (1 - _clearlyBetter)) {
          best = entry;
          break;
        }
      }
    }
    current.value = ServerRecommendation(
      server: best.key,
      source: source,
      activity: activity,
      score: best.value,
    );
  }
}
