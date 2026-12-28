import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter/widgets.dart';
import 'package:flutter_wireguard/flutter_wireguard.dart' show DeGlitchNativeAutoConnect;
import 'package:flutter_wireguard/flutter_wireguard.dart' as wg;
import 'package:shared_preferences/shared_preferences.dart';

import 'connection_intent_service.dart';
import 'connectivity_preferences_service.dart';
import 'gateway_auto_connect_policy.dart';
import 'gateway_connection_gate.dart';
import 'gateway_server_selection_service.dart';
import 'more_preferences_service.dart';
import 'network_profile_service.dart';
import 'network_state_probe.dart';
import 'server_recommendation_service.dart';
import 'wireguard_service.dart';

/// Keeps Auto-connect users on the best server for their activity and network
/// profile while the app is running.
///
/// * Connection dropped: returns to the same server first, and looks for
///   another one only after three failed attempts.
/// * Up and working: compares servers every three minutes and lets
///   [GatewayAutoConnectPolicy] decide. It stays at least 30 minutes.
/// * Settings changed: waits until the user is done, then moves if another
///   server is clearly better for the new settings.
/// * Up but no traffic for about two minutes: moves to another server.
///
/// Mobile, desktop and tablet layouts all share this one instance.
///
/// It does not survive a force-quit; native VPN services handle that where the
/// operating system allows it.
class GatewayAutoConnectSupervisor with WidgetsBindingObserver {
  GatewayAutoConnectSupervisor._();

  static final GatewayAutoConnectSupervisor instance =
      GatewayAutoConnectSupervisor._();

  static const _candidateKey = 'deglitch.autoconnect.candidate.v1';
  static const _streakKey = 'deglitch.autoconnect.candidate_streak.v1';
  static const _connectedSinceKey = 'deglitch.autoconnect.last_switch_ms.v1';

  static const _pollInterval = Duration(seconds: 12);
  static const _assessmentInterval = Duration(minutes: 3);
  static const _healthCheckInterval = Duration(seconds: 30);

  /// A tunnel often returns by itself; wait before starting a new one.
  static const _dropGracePeriod = Duration(seconds: 8);

  /// About two minutes without any traffic.
  static const _failedChecksBeforeFailover = 4;

  static const _sameServerAttempts = 3;

  /// The user may try several activities in a row; act on the last one.
  static const _settingsSettleTime = Duration(minutes: 1);
  static const _minimumStayAfterSettings = Duration(minutes: 5);

  final WireGuardService _wireGuard = WireGuardService.instance;
  final MorePreferencesService _morePreferences =
      MorePreferencesService.instance;
  final GatewayServerSelectionService _selection =
      GatewayServerSelectionService();
  final GatewayAutoConnectPolicy _policy = const GatewayAutoConnectPolicy();
  final NetworkStateProbe _network = const NetworkStateProbe();

  final List<StreamSubscription<Object?>> _subscriptions = [];
  StreamSubscription<MorePreferences>? _cloudPreferenceSubscription;
  Timer? _retryTimer;
  Timer? _pollTimer;

  bool _started = false;
  bool _enabled = false;
  bool _busy = false;
  bool? _lastNativeUp;
  int _retryAttempt = 0;

  String? _intentKey;
  DateTime? _settingsChangedAt;
  DateTime? _connectedAt;
  int _failedReturns = 0;
  DateTime? _lastAssessment;

  DateTime? _lastHealthCheck;
  int _lastReceivedBytes = 0;
  int _failedHealthChecks = 0;
  int _failovers = 0;
  DateTime? _nextFailoverAllowed;

  /// The server this run was using; kept after a short drop when still good.
  String? _lastServerId;

  bool? _syncedEnabled;
  int? _syncedFingerprint;

  bool get _supported =>
      !kIsWeb &&
      const {
        TargetPlatform.android,
        TargetPlatform.iOS,
        TargetPlatform.windows,
        TargetPlatform.macOS,
        TargetPlatform.linux,
      }.contains(defaultTargetPlatform);

  bool get _strictStatus => defaultTargetPlatform == TargetPlatform.windows;

  bool get _active => _started && _enabled && _supported;

  Future<void> start() async {
    if (!_supported || _started) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);

    try {
      await _wireGuard.initialize();
    } catch (error) {
      debugPrint('Auto-connect could not read the saved server: $error');
    }
    if (!_started) return;
    _wireGuard.activeServerIdNotifier.addListener(_onActiveServerChanged);

    _subscriptions
      ..add(
        _wireGuard.statusStream.listen(
          _onNativeStatus,
          onError: (Object error) =>
              debugPrint('DēGlitch auto-connect status stream error: $error'),
        ),
      )
      ..add(_morePreferences.localChanges.listen(_applyPreference))
      ..add(
        ConnectivityPreferencesService.changes.listen(
          (_) => unawaited(_onSettingsChanged()),
        ),
      )
      ..add(
        NetworkProfileService.changes.listen(
          (_) => unawaited(_onSettingsChanged()),
        ),
      );
    _subscribeCloudPreferences();

    _pollTimer = Timer.periodic(_pollInterval, (_) => unawaited(_check()));
    await _loadSettings();
  }

  Future<void> onAuthChanged() async {
    if (!_started || !_supported) return;
    await _cloudPreferenceSubscription?.cancel();
    _subscribeCloudPreferences();
    await _loadSettings();
  }

  void _subscribeCloudPreferences() {
    _cloudPreferenceSubscription = _morePreferences.watch().listen(
      _applyPreference,
      onError: (Object error) =>
          debugPrint('DēGlitch auto-connect preference sync error: $error'),
    );
  }

  Future<void> _loadSettings() async {
    try {
      _intentKey = (await ConnectionIntentService.instance.load()).key;
      // Refreshes the device copy in the background; a difference is reported
      // through ConnectivityPreferencesService.changes.
      unawaited(ConnectivityPreferencesService.instance.load());
      _applyPreference(await _morePreferences.load());
    } catch (error) {
      debugPrint('Could not load DēGlitch Auto-connect settings: $error');
    }
  }

  void _applyPreference(MorePreferences value) {
    final wasEnabled = _enabled;
    _enabled = value.autoConnect;
    if (_enabled) {
      unawaited(_syncNativeSupervisor());
      if (!wasEnabled) unawaited(_check());
      return;
    }
    unawaited(_syncNativeSupervisor());
    if (!wasEnabled) return;
    _retryTimer?.cancel();
    _retryTimer = null;
    _retryAttempt = 0;
    unawaited(_clearStreak());
  }

  Future<void> _onSettingsChanged() async {
    final key = (await ConnectionIntentService.instance.load()).key;
    if (key == _intentKey) return;
    _intentKey = key;
    // The regular check picks this up once the waiting time has passed.
    _settingsChangedAt = DateTime.now();
    unawaited(_syncNativeSupervisor());
  }

  /// Every connection, automatic or manual, restarts the waiting time.
  void _onActiveServerChanged() {
    final id = _wireGuard.activeServerIdNotifier.value;
    if (id == null) return;
    _lastServerId = id;
    _connectedAt = DateTime.now();
    _failedHealthChecks = 0;
    _lastReceivedBytes = 0;
    _lastHealthCheck = DateTime.now();
    unawaited(_rememberConnection());
  }

  Future<void> _rememberConnection() async {
    final store = await SharedPreferences.getInstance();
    await store.setInt(
      _connectedSinceKey,
      DateTime.now().toUtc().millisecondsSinceEpoch,
    );
    await _clearStreak();
  }

  void _onNativeStatus(wg.TunnelStatus status) {
    if (status.name != WireGuardService.tunnelName) return;
    final up = status.state == wg.TunnelState.up;
    final wasUp = _lastNativeUp;
    _lastNativeUp = up;
    if (up) {
      _retryTimer?.cancel();
      _retryTimer = null;
      _retryAttempt = 0;
    } else if (_enabled && wasUp == true) {
      _scheduleRetry(_dropGracePeriod);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _enabled) unawaited(_check());
  }

  Future<void> _check() async {
    if (!_active || _busy || _wireGuard.isChangingTunnel) return;
    // A drop is handled by its own timer, so it gets the full waiting time.
    if (_retryTimer != null) return;
    _busy = true;
    try {
      await _wireGuard.initialize();
      final status = await _readStatus();
      if (status?.state == wg.TunnelState.up) {
        _lastNativeUp = true;
        _retryAttempt = 0;
        if (await _trafficIsFlowing(status!)) {
          await _reassessIfDue();
        } else {
          await _failOver();
        }
        return;
      }
      if (status == null &&
          (_lastNativeUp == true ||
              await _wireGuard.getActiveServerId() != null)) {
        // Unknown is not the same as disconnected; ask again shortly.
        _scheduleRetry(_nextRetryDelay());
        return;
      }
      await _connect();
    } catch (error) {
      debugPrint('DēGlitch Auto-connect attempt failed: $error');
      _scheduleRetry(_nextRetryDelay());
    } finally {
      _busy = false;
    }
  }

  /// Connects to the best server, or a working fallback if none can be
  /// measured (some networks block the measurement packets).
  Future<void> _connect() => GatewayConnectionGate.run(() async {
    // The Auto-connect button may have connected while this was waiting.
    if (!_active || (await _readStatus())?.state == wg.TunnelState.up) return;

    final intent = await ConnectionIntentService.instance.load();
    final keepServer = _settingsChangedAt == null ? _lastServerId : null;
    _settingsChangedAt = null;
    if (keepServer != null &&
        !GatewayServerSelectionService.failedRecently(keepServer)) {
      await _returnTo(keepServer);
      return;
    }
    try {
      await _selection.connectRecommended(
        activity: intent.activity,
        preferLowLatency: intent.preferLowLatency,
        preferStability: intent.preferStability,
        strictStatus: _strictStatus,
        allowActiveTunnelSwitch: true,
        preferServerId: keepServer,
        shouldContinue: () => _active,
        onAssessed: ServerRecommendationService.instance.offer,
      );
      _lastAssessment = DateTime.now();
      return;
    } catch (error) {
      debugPrint('Best-server selection unavailable: $error');
    }
    if (!_active) return;

    await _wireGuard.connectToServer(
      await _selection.fallbackServerId(),
      strictStatus: _strictStatus,
    );
    if ((await _waitForTunnelUp())?.state != wg.TunnelState.up) {
      throw StateError('Native platform did not confirm the saved VPN tunnel.');
    }
  });

  Future<void> _returnTo(String serverId) async {
    try {
      await _wireGuard.connectToServer(serverId, strictStatus: _strictStatus);
      if ((await _waitForTunnelUp())?.state != wg.TunnelState.up) {
        throw StateError('The previous server did not come back.');
      }
    } catch (_) {
      // Being offline is not the server's fault, so it does not count.
      if (await _network.internetReachable()) {
        _failedReturns++;
        if (_failedReturns >= _sameServerAttempts) {
          _selection.markFailed(serverId);
          _lastServerId = null;
          _failedReturns = 0;
        }
      }
      rethrow;
    }
  }

  Future<bool> _trafficIsFlowing(wg.TunnelStatus status) async {
    final now = DateTime.now();
    final last = _lastHealthCheck;
    if (last != null && now.difference(last) < _healthCheckInterval) {
      return true;
    }
    _lastHealthCheck = now;

    // Real traffic is proof enough; handshakes alone stay below this size.
    final received = status.rx - _lastReceivedBytes;
    _lastReceivedBytes = status.rx;
    final ok = received > 4096 || await _network.internetReachable();
    if (ok) {
      _failedHealthChecks = 0;
      _failedReturns = 0;
      _failovers = 0;
      _nextFailoverAllowed = null;
      final id = _wireGuard.activeServerIdNotifier.value;
      if (id != null) await _selection.markWorking(id);
      return true;
    }
    _failedHealthChecks++;
    return _failedHealthChecks < _failedChecksBeforeFailover;
  }

  Future<void> _failOver() async {
    final now = DateTime.now();
    final allowed = _nextFailoverAllowed;
    if (allowed != null && now.isBefore(allowed)) return;
    // Wait 2, 4, 8, 16, then 30 minutes between failovers, so a device that is
    // simply offline does not keep changing servers.
    _failovers++;
    final minutes = _failovers >= 5 ? 30 : 1 << _failovers;
    _nextFailoverAllowed = now.add(Duration(minutes: minutes));
    _failedHealthChecks = 0;

    await GatewayConnectionGate.run(() async {
      if (!_active) return;
      final id = _wireGuard.activeServerIdNotifier.value;
      debugPrint('Auto-connect: no traffic through $id, changing server.');
      if (id != null) _selection.markFailed(id);
      _lastServerId = null;
      _failedReturns = 0;
      await _wireGuard.stopForSwitch();
    });
    await _connect();
  }

  bool _settingsReady(DateTime now) {
    final changedAt = _settingsChangedAt;
    if (changedAt == null) return false;
    final connectedAt = _connectedAt;
    return now.difference(changedAt) >= _settingsSettleTime &&
        (connectedAt == null ||
            now.difference(connectedAt) >= _minimumStayAfterSettings);
  }

  Future<void> _reassessIfDue() async {
    final now = DateTime.now();
    final last = _lastAssessment;
    final settingsChanged = _settingsReady(now);
    if (!settingsChanged &&
        last != null &&
        now.difference(last) < _assessmentInterval) {
      return;
    }
    _lastAssessment = now;
    if (settingsChanged) _settingsChangedAt = null;

    final intent = await ConnectionIntentService.instance.load();
    final assessment = await _selection.assess(
      activity: intent.activity,
      preferLowLatency: intent.preferLowLatency,
      preferStability: intent.preferStability,
    );
    ServerRecommendationService.instance.offer(assessment);
    final candidate = assessment.best;
    final activeId = await _wireGuard.getActiveServerId();
    if (candidate == null || candidate.server.id == activeId) {
      await _clearStreak();
      return;
    }

    double? activeScore;
    for (final item in assessment.rankings) {
      if (item.server.id == activeId) activeScore = item.score;
    }

    final store = await SharedPreferences.getInstance();
    final streak = store.getString(_candidateKey) == candidate.server.id
        ? (store.getInt(_streakKey) ?? 0) + 1
        : 1;
    await store.setString(_candidateKey, candidate.server.id);
    await store.setInt(_streakKey, streak);
    final since = store.getInt(_connectedSinceKey);

    final decision = _policy.evaluate(
      activeGatewayId: activeId,
      candidateGatewayId: candidate.server.id,
      activeScore: activeScore,
      candidateScore: candidate.score,
      consecutiveBetterAssessments: streak,
      nowUtc: DateTime.now().toUtc(),
      connectedSinceUtc: since == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(since, isUtc: true),
      activeGatewayHealthy: !assessment.activeGatewayUnhealthy,
      userChangedSettings: settingsChanged,
    );
    debugPrint(
      'DēGlitch Auto-connect (${intent.activity}): '
      '${activeId ?? 'unknown'}=${activeScore?.toStringAsFixed(1) ?? '?'}, '
      '${candidate.server.id}=${candidate.score.toStringAsFixed(1)}; '
      '${decision.reason}',
    );
    if (!decision.shouldSwitch) return;

    await GatewayConnectionGate.run(() async {
      if (!_active) return;
      await _selection.connectRecommended(
        activity: intent.activity,
        preferLowLatency: intent.preferLowLatency,
        preferStability: intent.preferStability,
        strictStatus: _strictStatus,
        allowActiveTunnelSwitch: true,
        recoveryServerId: await _selection.fallbackServerId(),
        shouldContinue: () => _active,
        assessment: assessment,
      );
    });
  }

  Future<void> _syncNativeSupervisor() async {
    try {
      final native = DeGlitchNativeAutoConnect.instance;
      final capabilities = await native.capabilities();
      if (capabilities['nativeBackgroundSupervisor'] != true) return;
      final enabled = _enabled;
      final intent = await ConnectionIntentService.instance.load();
      final profiles = enabled
          ? await _wireGuard.loadAutoConnectProfiles()
          : const <Map<String, String>>[];
      final fingerprint = Object.hashAll([
        intent.key,
        for (final profile in profiles)
          Object.hash(
            profile['id'],
            profile['probeHost'],
            profile['config']?.hashCode,
          ),
      ]);
      if (_syncedEnabled == enabled && _syncedFingerprint == fingerprint) {
        return;
      }
      await native.configureAutoConnect(
        enabled: enabled,
        profiles: profiles,
        activeGatewayId: enabled ? await _wireGuard.getActiveServerId() : null,
        activity: intent.activity,
        preferLowLatency: intent.preferLowLatency,
        preferStability: intent.preferStability,
      );
      _syncedEnabled = enabled;
      _syncedFingerprint = fingerprint;
    } on MissingPluginException {
      // This platform has no background helper; the app does the work itself.
    } catch (error) {
      debugPrint('Native Auto-connect sync is unavailable: $error');
    }
  }

  Future<void> _clearStreak() async {
    final store = await SharedPreferences.getInstance();
    await store.remove(_candidateKey);
    await store.remove(_streakKey);
  }

  Future<wg.TunnelStatus?> _readStatus() async {
    try {
      final strict = await _wireGuard.getStatusStrict();
      if (strict != null) return strict;
    } catch (error) {
      final fallback = await _wireGuard.getStatus();
      if (fallback != null) return fallback;
      rethrow;
    }
    return _wireGuard.getStatus();
  }

  Future<wg.TunnelStatus?> _waitForTunnelUp() async {
    wg.TunnelStatus? latest;
    for (var attempt = 0; attempt < 24; attempt++) {
      latest = await _readStatus();
      if (latest?.state == wg.TunnelState.up) return latest;
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    return latest;
  }

  Duration _nextRetryDelay() {
    _retryAttempt++;
    final step = _retryAttempt > 4 ? 4 : _retryAttempt - 1;
    return Duration(seconds: 10 * (1 << step)); // 10, 20, 40, 80, 160 s
  }

  void _scheduleRetry(Duration delay) {
    if (!_active) return;
    _retryTimer?.cancel();
    _retryTimer = Timer(delay, () {
      _retryTimer = null;
      unawaited(_check());
    });
  }

  Future<void> stop() async {
    if (!_started) return;
    _started = false;
    _enabled = false;
    WidgetsBinding.instance.removeObserver(this);
    _wireGuard.activeServerIdNotifier.removeListener(_onActiveServerChanged);
    _retryTimer?.cancel();
    _pollTimer?.cancel();
    _retryTimer = null;
    _pollTimer = null;
    final subscriptions = [..._subscriptions];
    _subscriptions.clear();
    for (final subscription in subscriptions) {
      await subscription.cancel();
    }
    await _cloudPreferenceSubscription?.cancel();
    _cloudPreferenceSubscription = null;
    _lastNativeUp = null;
    _syncedEnabled = null;
    _syncedFingerprint = null;
  }
}
