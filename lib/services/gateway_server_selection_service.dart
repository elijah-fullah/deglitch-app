import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_wireguard/flutter_wireguard.dart' as wg;
import 'package:shared_preferences/shared_preferences.dart';

import '../model/de_glitch_server.dart';
import 'gateway_catalogue_service.dart';
import 'gateway_quality_probe_service.dart';
import 'network_state_probe.dart';
import 'wireguard_service.dart';

/// A transparent, deterministic ranking of one local client profile/gateway.
class GatewayServerRanking {
  const GatewayServerRanking({
    required this.server,
    required this.catalogueEntry,
    required this.measurement,
    required this.score,
    required this.evidence,
    this.postConnectVerification,
  });

  final DeGlitchServer server;

  /// Null when the published server list could not be reached.
  final GatewayCatalogueEntry? catalogueEntry;
  final GatewayQualityMeasurement measurement;

  /// Lower is better. This is a relative rule-based comparison index,
  /// not a probability, benchmark grade, or predicted application speed.
  final double score;
  final List<String> evidence;

  /// A fresh echo window measured after the selected tunnel was started.
  /// It verifies the selected gateway path, but is not the same observation
  /// window used to calculate [score].
  final GatewayQualityMeasurement? postConnectVerification;
}

class GatewaySelectionAssessment {
  GatewaySelectionAssessment({
    required this.activity,
    required this.assessedAtUtc,
    required List<GatewayServerRanking> rankings,
    required List<String> excludedGateways,
    required this.probesMayUseActiveVpnRoute,
    this.activeServerId,
    this.activeGatewayUnhealthy = false,
    this.activeGatewayHealthReason,
  }) : rankings = List.unmodifiable(rankings),
       excludedGateways = List.unmodifiable(excludedGateways);

  final String activity;
  final DateTime assessedAtUtc;
  final List<GatewayServerRanking> rankings;
  final List<String> excludedGateways;
  final bool probesMayUseActiveVpnRoute;
  final String? activeServerId;
  /// True only when the catalogue explicitly reports the active gateway as
  /// offline or critical. Missing/stale health is unknown, not unhealthy.
  final bool activeGatewayUnhealthy;
  final String? activeGatewayHealthReason;

  GatewayServerRanking? get best => rankings.isEmpty ? null : rankings.first;

  bool get candidateSpecificThroughputMeasured => false;

  String get limitation => activity.toLowerCase() == 'streaming'
      ? 'Candidate-specific throughput was not measured. This comparison uses gateway-edge RTT, RTT variation, UDP probe non-response and fresh server load only.'
      : 'This comparison uses gateway-edge RTT, RTT variation, UDP probe non-response and fresh server load. It does not measure application-server performance.';

  String get routeCaveat => probesMayUseActiveVpnRoute
      ? 'At least one candidate probe could not prove physical-underlay routing and is excluded from ranking. The active tunnel remains connected.'
      : 'Candidate measurements were collected through a native physical-underlay route and are independent of the active DēGlitch tunnel.';
}

/// Ranks gateways from current client-to-gateway UDP probes and fresh server
/// agent heartbeats. Switching an active connection is opt-in and includes
/// post-switch verification plus restoration of the previous profile, or a
/// prevalidated recovery profile if the starting gateway identity is unknown.
class GatewayServerSelectionService {
  GatewayServerSelectionService({
    GatewayCatalogueService? catalogueService,
    GatewayQualityProbeService? probeService,
    WireGuardService? wireGuardService,
  }) : _catalogue = catalogueService ?? GatewayCatalogueService(),
       _probes = probeService ?? GatewayQualityProbeService(),
       _wireGuard = wireGuardService ?? WireGuardService.instance;

  static const Duration _maximumAgentAge = Duration(minutes: 5);
  static const Duration _maximumProbeAge = Duration(minutes: 5);

  final GatewayCatalogueService _catalogue;
  final GatewayQualityProbeService _probes;
  final WireGuardService _wireGuard;
  final NetworkStateProbe _network = const NetworkStateProbe();

  /// How long a server is skipped after a connection through it failed.
  static const Duration _failureCooldown = Duration(minutes: 10);

  /// Other servers cannot always be measured while the VPN is on. Their last
  /// direct measurement stays usable for this long.
  static const Duration _maximumRememberedAge = Duration(minutes: 30);

  static const String _lastWorkingKey = 'deglitch.autoconnect.last_working.v1';

  static final Map<String, DateTime> _failedAt = <String, DateTime>{};
  static final Map<String, GatewayQualityMeasurement> _remembered =
      <String, GatewayQualityMeasurement>{};

  static bool failedRecently(String serverId) {
    final time = _failedAt[serverId];
    return time != null && DateTime.now().difference(time) < _failureCooldown;
  }

  void markFailed(String serverId) {
    _failedAt[serverId] = DateTime.now();
    _remembered.remove(serverId);
  }

  Future<void> markWorking(String serverId) async {
    _failedAt.remove(serverId);
    final store = await SharedPreferences.getInstance();
    if (store.getString(_lastWorkingKey) == serverId) return;
    await store.setString(_lastWorkingKey, serverId);
  }

  /// The server to use when none could be measured: the last one that carried
  /// traffic, the selected one, then the default. Failed servers are skipped.
  Future<String> fallbackServerId() async {
    final store = await SharedPreferences.getInstance();
    final lastWorking = store.getString(_lastWorkingKey);
    final candidates = <String>[
      if (lastWorking != null) lastWorking,
      await _wireGuard.getSelectedServerId(),
      DeGlitchServerCatalogue.defaultServerId,
      for (final server in DeGlitchServerCatalogue.servers) server.id,
    ];
    return candidates.firstWhere(
      (id) => DeGlitchServerCatalogue.isCurrentId(id) && !failedRecently(id),
      orElse: () => DeGlitchServerCatalogue.defaultServerId,
    );
  }

  Future<GatewayCatalogueSnapshot?> _loadCatalogue() async {
    try {
      return await _catalogue.loadPublished().timeout(
        const Duration(seconds: 6),
      );
    } catch (error) {
      // Published health only refines the ranking; the device's own
      // measurements are enough to choose a server.
      debugPrint('Published server list unavailable; measuring only: $error');
      return null;
    }
  }

  Future<GatewaySelectionAssessment> assess({
    required String activity,
    bool preferLowLatency = true,
    bool preferStability = true,
    bool askNativeStatus = true,
  }) async {
    _ensureSupportedPlatform();
    await _wireGuard.initialize();
    final tunnelActive = askNativeStatus
        ? (await _wireGuard.getStatusStrict())?.state == wg.TunnelState.up
        : _wireGuard.activeServerIdNotifier.value != null;
    final activeServerId = tunnelActive
        ? await _wireGuard.getActiveServerId()
        : null;

    final markerBefore = _wireGuard.activeServerIdNotifier.value;
    final catalogueFuture = _loadCatalogue();
    // While the VPN is on, only probes that a native adapter sends outside the
    // tunnel can compare servers. Without the VPN, ordinary probes already use
    // the direct network, so they work on every platform.
    final measurements = await _probes.probeAll(
      measuredWhileDglitchTunnelActive: tunnelActive,
      activeDglitchServerId: activeServerId,
      independentUnderlay: tunnelActive,
    );
    // If the VPN was started meanwhile, these probes may have used it.
    final measuredDirectly =
        !tunnelActive &&
        !_wireGuard.isChangingTunnel &&
        _wireGuard.activeServerIdNotifier.value == markerBefore;
    final catalogue = await catalogueFuture;
    final measurementsByEndpoint = {
      for (final measurement in measurements)
        measurement.endpointId: measurement,
    };

    final rankings = <GatewayServerRanking>[];
    final excluded = <String>[];
    final now = DateTime.now().toUtc();
    GatewayCatalogueEntry? entryFor(DeGlitchServer server) {
      for (final entry
          in catalogue?.endpoints ?? const <GatewayCatalogueEntry>[]) {
        if (entry.endpointId == server.endpointId &&
            entry.gatewayId == server.gatewayId) {
          return entry;
        }
      }
      return null;
    }

    final activeEntry = activeServerId == null
        ? null
        : entryFor(DeGlitchServerCatalogue.byId(activeServerId));
    final activeExplicitlyOffline = activeEntry?.operationalStatus == 'offline';
    final activeCritical = activeEntry != null &&
        activeEntry.isAgentHealthFresh(now: now, maxAge: _maximumAgentAge) && (
        activeEntry.capacityState == 'critical' ||
        (activeEntry.cpuPercent != null && activeEntry.cpuPercent! >= 95) ||
        (activeEntry.memoryPercent != null && activeEntry.memoryPercent! >= 95));
    var activeGatewayUnhealthy = activeExplicitlyOffline || activeCritical;
    String? activeGatewayHealthReason = activeExplicitlyOffline
        ? 'The gateway catalogue explicitly reports the active gateway offline.'
        : activeCritical ? 'The gateway agent reports critical resource utilization.' : null;
    if (tunnelActive) {
      excluded.add(
        'DēGlitch is connected. Candidate ranking uses only native probes explicitly bound to the physical underlay; tunneled or unknown-route samples are excluded.',
      );
    }

    for (final server in DeGlitchServerCatalogue.servers) {
      if (failedRecently(server.id)) {
        excluded.add('${server.name}: a recent connection failed.');
        continue;
      }
      final entry = entryFor(server);
      if (entry?.operationalStatus == 'offline') {
        excluded.add('${server.name}: reported offline.');
        continue;
      }
      // Load figures only count while the server's agent is reporting.
      final load =
          entry != null &&
              entry.isAgentHealthFresh(now: now, maxAge: _maximumAgentAge)
          ? entry
          : null;
      if (load != null &&
          (load.capacityState == 'critical' ||
              (load.cpuPercent ?? 0) >= 95 ||
              (load.memoryPercent ?? 0) >= 95)) {
        excluded.add('${server.name}: overloaded.');
        continue;
      }

      final latest = measurementsByEndpoint[server.endpointId];
      final isDirect =
          latest != null &&
          (measuredDirectly || latest.isIndependentUnderlay);
      GatewayQualityMeasurement? measurement;
      if (latest != null && isDirect) {
        if (_isUsable(latest, now, _maximumProbeAge)) {
          measurement = latest;
          _remembered[server.id] = latest;
        } else {
          _remembered.remove(server.id);
        }
      } else {
        final remembered = _remembered[server.id];
        if (remembered != null &&
            _isUsable(remembered, now, _maximumRememberedAge)) {
          measurement = remembered;
        }
      }
      if (measurement == null) {
        excluded.add('${server.name}: not enough replies to measure it.');
        continue;
      }

      final score = _score(
        activity,
        measurement,
        load,
        preferLowLatency: preferLowLatency,
        preferStability: preferStability,
      );
      rankings.add(
        GatewayServerRanking(
          server: server,
          catalogueEntry: entry,
          measurement: measurement,
          score: score,
          evidence: [
            '${measurement.responses}/${measurement.attempts} gateway UDP challenges received',
            'Median RTT ${measurement.medianRttMs!.toStringAsFixed(1)} ms',
            'P95 RTT ${measurement.p95RttMs!.toStringAsFixed(1)} ms',
            'Mean absolute successive RTT delta ${measurement.rttVariationMs!.toStringAsFixed(1)} ms',
            'UDP probe non-response ${measurement.probeNonResponsePercent!.toStringAsFixed(1)}%',
            if (load?.cpuPercent != null)
              'Gateway CPU ${load!.cpuPercent!.toStringAsFixed(1)}%',
            if (load?.memoryPercent != null)
              'Gateway memory ${load!.memoryPercent!.toStringAsFixed(1)}%',
            measurement.routeContextLabel,
          ],
        ),
      );
    }

    if (!activeGatewayUnhealthy && activeServerId != null && rankings.isNotEmpty) {
      final activeMeasurements = measurementsByEndpoint.values
          .where((measurement) => measurement.serverId == activeServerId)
          .toList();
      final activeMeasurement = activeMeasurements.isEmpty ? null : activeMeasurements.first;
      if (activeMeasurement != null &&
          activeMeasurement.isIndependentUnderlay &&
          activeMeasurement.attempts >= 8 &&
          activeMeasurement.responses == 0) {
        activeGatewayUnhealthy = true;
        activeGatewayHealthReason = 'The active gateway received zero replies across an independently bound probe window while another gateway responded.';
      }
    }

    rankings.sort((a, b) => a.score.compareTo(b.score));
    return GatewaySelectionAssessment(
      activity: activity,
      assessedAtUtc: now,
      rankings: rankings,
      excludedGateways: excluded,
      probesMayUseActiveVpnRoute:
          tunnelActive && measurements.any((m) => !m.isIndependentUnderlay),
      activeServerId: activeServerId,
      activeGatewayUnhealthy: activeGatewayUnhealthy,
      activeGatewayHealthReason: activeGatewayHealthReason,
    );
  }

  static bool _isUsable(
    GatewayQualityMeasurement measurement,
    DateTime now,
    Duration maxAge,
  ) =>
      measurement.isFresh(now: now, maxAge: maxAge) &&
      measurement.hasEnoughSamples &&
      measurement.medianRttMs != null &&
      measurement.p95RttMs != null &&
      measurement.rttVariationMs != null &&
      measurement.probeNonResponsePercent != null;

  /// Connects to the best measured gateway and checks that it really works.
  ///
  /// * Not connected: tries the servers in order until one works.
  /// * Connected: changes to the best server only with
  ///   [allowActiveTunnelSwitch], and returns to the previous one on failure.
  ///
  /// [preferServerId] is kept when it is almost as good as the best one, so a
  /// short drop does not also change the server. [assessment] reuses a
  /// comparison that was just made.
  Future<GatewayServerRanking> connectRecommended({
    required String activity,
    bool preferLowLatency = true,
    bool preferStability = true,
    bool strictStatus = true,
    bool allowActiveTunnelSwitch = false,
    String? recoveryServerId,
    String? preferServerId,
    bool Function()? shouldContinue,
    void Function(GatewaySelectionAssessment assessment)? onAssessed,
    GatewaySelectionAssessment? assessment,
  }) async {
    _ensureSupportedPlatform();
    await _wireGuard.initialize();

    // Null means the tunnel was never registered on this device.
    final status = strictStatus
        ? await _wireGuard.getStatusStrict()
        : await _wireGuard.getStatus();
    final wasConnected = status?.state == wg.TunnelState.up;
    if (status != null &&
        !wasConnected &&
        status.state != wg.TunnelState.down) {
      throw StateError(
        'The VPN is changing state. Wait until the tunnel is fully up or down before auto-connect.',
      );
    }
    if (wasConnected && !allowActiveTunnelSwitch) {
      throw StateError(
        'A DēGlitch VPN is already active. Confirm the switch before auto-connect changes it.',
      );
    }

    final previousServerId = wasConnected
        ? await _wireGuard.getActiveServerId()
        : null;
    final restoreServerId = previousServerId ?? recoveryServerId;
    if (wasConnected) {
      if (restoreServerId == null ||
          !DeGlitchServerCatalogue.containsId(restoreServerId)) {
        throw StateError(
          'The active gateway is unidentified and no valid recovery profile is available. The existing tunnel was left untouched.',
        );
      }
      // Make sure the way back works before touching the running tunnel.
      await _wireGuard.prepareProfile(restoreServerId);
    }

    final comparison =
        assessment ??
        await assess(
          activity: activity,
          preferLowLatency: preferLowLatency,
          preferStability: preferStability,
        );
    onAssessed?.call(comparison);
    final candidates = [...comparison.rankings];
    if (candidates.isEmpty) {
      throw StateError(
        wasConnected
            ? 'No other server could be measured. The current connection was kept.'
            : 'No server answered the measurements.',
      );
    }

    final preferred = candidates.indexWhere(
      (item) => item.server.id == preferServerId,
    );
    if (preferred > 0 &&
        candidates[preferred].score <= candidates.first.score * 1.25) {
      candidates.insert(0, candidates.removeAt(preferred));
    }

    // Already on the best server: do not interrupt it.
    if (wasConnected && candidates.first.server.id == previousServerId) {
      return candidates.first;
    }

    Object? failure;
    // A running connection is interrupted for one attempt at most.
    for (final candidate in wasConnected ? candidates.take(1) : candidates) {
      if (shouldContinue?.call() == false) {
        throw StateError('Auto-connect was switched off.');
      }
      try {
        final verification = await _connectAndVerify(
          candidate.server,
          strictStatus: strictStatus,
        );
        await markWorking(candidate.server.id);
        return GatewayServerRanking(
          server: candidate.server,
          catalogueEntry: candidate.catalogueEntry,
          measurement: candidate.measurement,
          score: candidate.score,
          evidence: candidate.evidence,
          postConnectVerification: verification,
        );
      } catch (error) {
        failure = error;
        markFailed(candidate.server.id);
        debugPrint('${candidate.server.name} did not work: $error');
      }
    }

    if (shouldContinue?.call() == false) {
      throw StateError('Auto-connect was switched off.');
    }
    if (!wasConnected) {
      await _wireGuard.stopForSwitch();
      throw StateError('No measured server could be connected. $failure');
    }
    final triedName = candidates.first.server.name;
    final restoreName = DeGlitchServerCatalogue.byId(restoreServerId!).name;
    await _wireGuard.connectToServer(
      restoreServerId,
      strictStatus: strictStatus,
    );
    if ((await _waitForTunnelUp())?.state != wg.TunnelState.up) {
      throw StateError(
        '$triedName did not work and $restoreName could not be restored.',
      );
    }
    throw StateError(
      '$triedName did not work, so $restoreName was restored.',
    );
  }

  /// A tunnel can be "up" while nothing gets through, so ask the gateway for
  /// an answer, or reach the internet, before calling it connected.
  Future<GatewayQualityMeasurement?> _connectAndVerify(
    DeGlitchServer server, {
    required bool strictStatus,
  }) async {
    await _wireGuard.connectToServer(server.id, strictStatus: strictStatus);
    if ((await _waitForTunnelUp())?.state != wg.TunnelState.up) {
      throw StateError(
        'The selected gateway did not reach native VPN UP state.',
      );
    }
    for (var attempt = 0; attempt < 3; attempt++) {
      if (attempt > 0) await Future<void>.delayed(const Duration(seconds: 2));
      if (await _network.internetReachable()) return null;
      final probe = await _probes.probeServer(
        server,
        measuredWhileDglitchTunnelActive: true,
        activeDglitchServerId: server.id,
      );
      if (probe.responses >= 3) {
        await _probes.recordMeasurement(probe);
        return probe;
      }
    }
    throw StateError('The tunnel started, but no traffic gets through.');
  }

  Future<wg.TunnelStatus?> _waitForTunnelUp() async {
    wg.TunnelStatus? latest;
    for (var attempt = 0; attempt < 20; attempt++) {
      latest = await _wireGuard.getStatus();
      if (latest?.state == wg.TunnelState.up) return latest;
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    return latest;
  }

  double _score(
    String activity,
    GatewayQualityMeasurement measurement,
    GatewayCatalogueEntry? load, {
    required bool preferLowLatency,
    required bool preferStability,
  }) {
    var result = score(
      activity: activity,
      medianMs: measurement.medianRttMs!,
      p95Ms: measurement.p95RttMs!,
      variationMs: measurement.rttVariationMs!,
      lossPercent: measurement.probeNonResponsePercent!,
      preferLowLatency: preferLowLatency,
      preferStability: preferStability,
    );
    final cpu = load?.cpuPercent;
    final memory = load?.memoryPercent;
    if (cpu != null) result += math.max(0.0, cpu - 60.0) * 0.15;
    if (memory != null) result += math.max(0.0, memory - 75.0) * 0.10;
    if (load?.capacityState == 'warning') result += 8.0;
    return result;
  }

  /// How well a server fits an activity. Lower is better.
  static double score({
    required String activity,
    required double medianMs,
    required double p95Ms,
    required double variationMs,
    required double lossPercent,
    required bool preferLowLatency,
    required bool preferStability,
  }) {
    late double medianWeight;
    late double p95Weight;
    late double variationWeight;
    late double lossWeight;
    switch (activity.toLowerCase()) {
      case 'gaming':
        medianWeight = 0.35;
        p95Weight = 0.25;
        variationWeight = 0.25;
        lossWeight = 1.80;
        break;
      case 'video call':
      case 'video calls':
        medianWeight = 0.18;
        p95Weight = 0.22;
        variationWeight = 0.28;
        lossWeight = 2.20;
        break;
      case 'streaming':
        medianWeight = 0.15;
        p95Weight = 0.20;
        variationWeight = 0.12;
        lossWeight = 1.60;
        break;
      case 'studying':
        medianWeight = 0.25;
        p95Weight = 0.25;
        variationWeight = 0.20;
        lossWeight = 1.60;
        break;
      case 'development':
        medianWeight = 0.22;
        p95Weight = 0.22;
        variationWeight = 0.26;
        lossWeight = 1.70;
        break;
      case 'travel':
        medianWeight = 0.18;
        p95Weight = 0.24;
        variationWeight = 0.30;
        lossWeight = 2.10;
        break;
      default:
        medianWeight = 0.25;
        p95Weight = 0.25;
        variationWeight = 0.20;
        lossWeight = 1.60;
    }

    if (!preferLowLatency) {
      medianWeight *= 0.60;
      p95Weight *= 0.80;
    }
    if (!preferStability) {
      variationWeight *= 0.60;
      lossWeight *= 0.80;
    }

    return medianMs * medianWeight +
        p95Ms * p95Weight +
        variationMs * variationWeight +
        lossPercent * lossWeight;
  }

  void _ensureSupportedPlatform() {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.windows &&
            defaultTargetPlatform != TargetPlatform.iOS &&
            defaultTargetPlatform != TargetPlatform.macOS &&
            defaultTargetPlatform != TargetPlatform.linux)) {
      throw UnsupportedError(
        'Gateway auto-selection requires a supported native DēGlitch client.',
      );
    }
  }
}
