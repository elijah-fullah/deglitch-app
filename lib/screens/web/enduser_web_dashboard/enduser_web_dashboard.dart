import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:flutter_wireguard/flutter_wireguard.dart' as wg;
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import '../../../model/de_glitch_server.dart';
import '../../../services/ai_assistant_service.dart';
import '../../../services/activity_aware_diagnostics_service.dart';
import '../../../services/android_network_probe_service.dart';
import '../../../services/connection_history_service.dart';
import '../../../services/connectivity_preferences_service.dart';
import '../../../services/gateway_catalogue_service.dart';
import '../../../services/gateway_server_selection_service.dart';
import '../../../services/server_recommendation_service.dart';
import '../../../services/security_privacy_settings_service.dart';
import '../../../services/wireguard_service.dart';
import '../../../services/dg_ui_text.dart';
import '../../../widgets/web_dashboard_shimmer.dart';
import '../../../widgets/gateway_quality_panel.dart';

class EndUserWebDashboard extends StatefulWidget {
  const EndUserWebDashboard({super.key});

  @override
  State<EndUserWebDashboard> createState() => _EndUserWebDashboardState();
}

class _EndUserWebDashboardState extends State<EndUserWebDashboard>
    with SingleTickerProviderStateMixin {
  static const _navy = Color(0xFF202F68);
  static const _deep = Color(0xFF14275B);
  static const _blue = Color(0xFF087CF0);
  static const _sky = Color(0xFF48B7F2);
  static const _line = Color(0xFFDFE9F5);
  static const _muted = Color(0xFF7889A8);
  static const _green = Color(0xFF18A66A);
  static const _amber = Color(0xFFE9A43A);
  static const _red = Color(0xFFD9515B);

  late Future<_WebDashboardSnapshot> _snapshotFuture;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _historyStream;
  late final Stream<DgSecurityPrivacySettings> _securitySettingsStream;
  late final StreamSubscription<GatewayCatalogueSnapshot> _gatewayCatalogueSubscription;
  StreamSubscription<wg.TunnelStatus>? _tunnelStatusSubscription;
  late final AnimationController _routeAnimation;
  Timer? _refreshTimer;
  Timer? _trafficPollTimer;
  GatewayCatalogueSnapshot? _latestCatalogue;
  String? _lastGatewayObservationKey;

  final List<_TrafficSample> _trafficSamples = <_TrafficSample>[];
  bool _connectionActionBusy = false;
  bool? _pendingTunnelState;
  Completer<void>? _pendingTunnelConfirmation;
  String? _connectionPhase;
  bool _hasLiveTunnelStatus = false;
  bool? _liveTunnelActive;
  int? _liveReceivedBytes;
  int? _liveSentBytes;
  bool _activitySaveBusy = false;
  bool _windowsStatusAccessRequested = false;
  DateTime _lastRefresh = DateTime.now();
  DateTime? _previousTrafficSampleAt;
  int? _previousReceivedBytes;
  int? _previousSentBytes;
  double? _receiveMbps;
  double? _sendMbps;
  ActivityAwareDiagnosticsResult? _latestDiagnostics =
      ActivityAwareDiagnosticsService.latestResult.value;
  AndroidPublicEgressCheck? _latestEgressCheck;
  bool _diagnosticsRunning = false;
  String? _diagnosticsFailure;

  bool get _deviceDiagnosticsAvailable =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.windows);

  bool get _nativeVpnAvailable {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.windows;
  }

  bool get _requiresStrictWindowsStatus =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  @override
  void initState() {
    super.initState();
    ActivityAwareDiagnosticsService.latestResult.addListener(
      _onSharedDiagnosticsChanged,
    );
    _routeAnimation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    )..repeat();
    WireGuardService.instance.selectedServerIdNotifier.addListener(_onLocalProfileChanged);
    WireGuardService.instance.activeServerIdNotifier.addListener(_onLocalProfileChanged);
    if (_nativeVpnAvailable) {
      _tunnelStatusSubscription = WireGuardService.instance.statusStream.listen(
        _onNativeTunnelStatusChanged,
        onError: (Object error, StackTrace stackTrace) {
          debugPrint('Native VPN status stream unavailable: $error');
        },
      );
    }
    ServerRecommendationService.instance
      ..current.addListener(_onRecommendationChanged)
      ..attach();
    _snapshotFuture = _loadSnapshot();
    _historyStream = ConnectionHistoryService.instance.watch().asBroadcastStream();
    _securitySettingsStream = SecurityPrivacySettingsService.instance.watch().asBroadcastStream();
    _gatewayCatalogueSubscription = GatewayCatalogueService()
        .watchPublished()
        .listen(
          (catalogue) {
            if (!mounted) return;
            setState(() {
              _latestCatalogue = catalogue;
              _recordGatewayThroughputSample(catalogue);
            });
          },
          onError: (Object error, StackTrace stackTrace) {
            debugPrint('Live gateway health stream unavailable: $error');
          },
        );
    _snapshotFuture.then((value) {
      if (!mounted) return;
      setState(() {
        _recordTrafficSample(value);
        _syncNativeTrafficPolling(value.tunnelActive == true);
      });
    });
    _refreshTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      _refresh();
    });
  }

  @override
  void dispose() {
    ActivityAwareDiagnosticsService.latestResult.removeListener(
      _onSharedDiagnosticsChanged,
    );
    ServerRecommendationService.instance
      ..current.removeListener(_onRecommendationChanged)
      ..detach();
    WireGuardService.instance.selectedServerIdNotifier.removeListener(_onLocalProfileChanged);
    WireGuardService.instance.activeServerIdNotifier.removeListener(_onLocalProfileChanged);
    _refreshTimer?.cancel();
    _trafficPollTimer?.cancel();
    _gatewayCatalogueSubscription.cancel();
    _tunnelStatusSubscription?.cancel();
    _routeAnimation.dispose();
    super.dispose();
  }

  /// Keeps the dashboard in sync with the native tunnel event stream.
  /// The event is authoritative; the periodic snapshot is only a fallback.
  void _onNativeTunnelStatusChanged(wg.TunnelStatus status) {
    if (!mounted) return;
    final isUp = status.state == wg.TunnelState.up;
    setState(() {
      _hasLiveTunnelStatus = true;
      _liveTunnelActive = isUp;
      _liveReceivedBytes = status.rx;
      _liveSentBytes = status.tx;
      _lastRefresh = DateTime.now();
      _recordTrafficCounters(
        nativeVpnAvailable: true,
        tunnelActive: isUp,
        receivedBytes: status.rx,
        sentBytes: status.tx,
      );
      _syncNativeTrafficPolling(isUp);

      // Ignore an old/down event while a connection is being established.
      // Only clear the pending phase when the native service confirms the
      // exact state requested by the user.
      if (_pendingTunnelState == isUp) {
        _connectionPhase = null;
        final confirmation = _pendingTunnelConfirmation;
        if (confirmation != null && !confirmation.isCompleted) {
          confirmation.complete();
        }
      }
    });
  }

  void _onLocalProfileChanged() {
    if (!mounted || !_nativeVpnAvailable) return;
    unawaited(_refresh());
  }

  void _syncNativeTrafficPolling(bool tunnelActive) {
    if (!_nativeVpnAvailable || !tunnelActive) {
      _trafficPollTimer?.cancel();
      _trafficPollTimer = null;
      return;
    }

    _trafficPollTimer ??= Timer.periodic(
      const Duration(seconds: 2),
      (_) => _pollNativeTraffic(),
    );
  }

  Future<_WebDashboardSnapshot> _loadSnapshot() async {
    GatewayCatalogueSnapshot? catalogue;
    ConnectivityPreferences preferences = const ConnectivityPreferences();
    bool? tunnelActive;
    String? selectedServerId;
    String? activeServerId;
    int? receivedBytes;
    int? sentBytes;
    String? tunnelStatusError;

    try {
      catalogue = await GatewayCatalogueService().loadPublished();
    } catch (error) {
      debugPrint('Web dashboard gateway catalogue unavailable: $error');
    }

    try {
      preferences = await ConnectivityPreferencesService().load();
    } catch (error) {
      debugPrint('Web dashboard activity preferences unavailable: $error');
    }

    if (_nativeVpnAvailable) {
      try {
        final wireGuard = WireGuardService.instance;
        await wireGuard.initialize();
        selectedServerId = wireGuard.selectedServerIdNotifier.value;
        activeServerId = wireGuard.activeServerIdNotifier.value;

        // On Windows, the plugin's first status/start/stop call launches its
        // elevated broker and can display UAC. Defer that privileged request
        // until the user presses a VPN control; do not prompt just for opening
        // the dashboard.
        if (!_requiresStrictWindowsStatus || _windowsStatusAccessRequested) {
          final status = _requiresStrictWindowsStatus
              ? await wireGuard.getStatusStrict()
              : await wireGuard.getStatus();
          tunnelActive =
              status == null ? null : status.state == wg.TunnelState.up;
          receivedBytes = status?.rx;
          sentBytes = status?.tx;
        }
      } catch (error) {
        if (_requiresStrictWindowsStatus) {
          // Do not keep retrying a failed elevated status request on the
          // periodic refresh timer. The next user VPN action can retry UAC.
          _windowsStatusAccessRequested = false;
        }
        tunnelStatusError = error.toString();
        debugPrint('Web dashboard native tunnel status unavailable: $error');
      }
    }

    return _WebDashboardSnapshot(
      catalogue: catalogue,
      preferences: preferences,
      tunnelActive: tunnelActive,
      selectedServerId: selectedServerId,
      activeServerId: activeServerId,
      receivedBytes: receivedBytes,
      sentBytes: sentBytes,
      tunnelStatusError: tunnelStatusError,
      nativeVpnAvailable: _nativeVpnAvailable,
    );
  }

  void _recordTrafficSample(_WebDashboardSnapshot data) {
    _recordTrafficCounters(
      nativeVpnAvailable: data.nativeVpnAvailable,
      tunnelActive: data.tunnelActive == true,
      receivedBytes: data.receivedBytes,
      sentBytes: data.sentBytes,
    );
  }

  void _recordTrafficCounters({
    required bool nativeVpnAvailable,
    required bool tunnelActive,
    required int? receivedBytes,
    required int? sentBytes,
  }) {
    final now = DateTime.now();
    if (!nativeVpnAvailable || !tunnelActive || receivedBytes == null || sentBytes == null) {
      _previousReceivedBytes = null;
      _previousSentBytes = null;
      _previousTrafficSampleAt = null;
      _receiveMbps = null;
      _sendMbps = null;
      return;
    }

    final previousAt = _previousTrafficSampleAt;
    final previousReceived = _previousReceivedBytes;
    final previousSent = _previousSentBytes;
    if (previousAt != null && previousReceived != null && previousSent != null) {
      final elapsed = now.difference(previousAt).inMilliseconds / 1000.0;
      final receivedDelta = receivedBytes - previousReceived;
      final sentDelta = sentBytes - previousSent;
      if (elapsed > 0 && receivedDelta >= 0 && sentDelta >= 0) {
        final rx = receivedDelta * 8 / elapsed / 1000000;
        final tx = sentDelta * 8 / elapsed / 1000000;
        _receiveMbps = rx.isFinite ? rx : null;
        _sendMbps = tx.isFinite ? tx : null;
        _trafficSamples.add(
          _TrafficSample(at: now, receiveMbps: rx, sendMbps: tx),
        );
      }
    }

    _previousReceivedBytes = receivedBytes;
    _previousSentBytes = sentBytes;
    _previousTrafficSampleAt = now;
    _trimTrafficHistory(now);
  }

  void _recordGatewayThroughputSample(GatewayCatalogueSnapshot catalogue) {
    final observed = catalogue.endpoints
        .where((entry) => entry.isHealthFresh() && entry.throughputMbps != null)
        .toList()
      ..sort((a, b) => (a.latencyMs ?? double.infinity)
          .compareTo(b.latencyMs ?? double.infinity));
    if (observed.isEmpty) return;

    final entry = observed.first;
    final measuredAt = entry.healthObservedAt ?? entry.updatedAt ?? DateTime.now().toUtc();
    final key = '${entry.endpointId}:${measuredAt.microsecondsSinceEpoch}:${entry.throughputMbps}';
    if (_lastGatewayObservationKey == key) return;
    _lastGatewayObservationKey = key;
    _trafficSamples.add(
      _TrafficSample(
        at: measuredAt.toLocal(),
        gatewayMbps: entry.throughputMbps,
      ),
    );
    _trimTrafficHistory(DateTime.now());
  }

  void _trimTrafficHistory(DateTime now) {
    final cutoff = now.subtract(const Duration(minutes: 60));
    _trafficSamples.removeWhere((sample) => sample.at.isBefore(cutoff));
    if (_trafficSamples.length > 240) {
      _trafficSamples.removeRange(0, _trafficSamples.length - 240);
    }
  }

  Future<void> _pollNativeTraffic() async {
    if (!mounted || !_nativeVpnAvailable || _connectionActionBusy) return;
    try {
      await WireGuardService.instance.initialize();
      final status = await WireGuardService.instance.getStatus();
      if (!mounted) return;
      final active = status?.state == wg.TunnelState.up;
      setState(() {
        _recordTrafficCounters(
          nativeVpnAvailable: true,
          tunnelActive: active,
          receivedBytes: status?.rx,
          sentBytes: status?.tx,
        );
        _syncNativeTrafficPolling(active);
      });
    } catch (error) {
      debugPrint('Native traffic counter poll failed: $error');
    }
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    final next = _loadSnapshot();
    setState(() {
      _lastRefresh = DateTime.now();
      _snapshotFuture = next;
    });
    try {
      final value = await next;
      if (!mounted) return;
      setState(() {
        _recordTrafficSample(value);
        _syncNativeTrafficPolling(value.tunnelActive == true);
      });
    } catch (error) {
      debugPrint('Web dashboard refresh failed: $error');
    }
  }

  void _onRecommendationChanged() {
    if (mounted) setState(() {});
  }

  void _onSharedDiagnosticsChanged() {
    final result = ActivityAwareDiagnosticsService.latestResult.value;
    if (!mounted || result == null || identical(result, _latestDiagnostics)) {
      return;
    }
    setState(() {
      _latestDiagnostics = result;
      _lastRefresh = result.completedAtUtc.toLocal();
      _diagnosticsFailure = null;
    });
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: DgText(DgUiText.translate(context, message)),
          backgroundColor: isError ? _red : _deep,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(18),
        ),
      );
  }

  /// Runs a bounded, user-requested test against public diagnostic targets.
  /// These results describe the current OS network path; they are not
  /// published gateway-agent measurements.
  Future<void> _runDashboardDiagnostics() async {
    if (!_deviceDiagnosticsAvailable || _diagnosticsRunning) return;

    setState(() {
      _diagnosticsRunning = true;
      _diagnosticsFailure = null;
    });

    try {
      final preferences = await ConnectivityPreferencesService().load();
      final activity = preferences.activityWasDeclared
          ? preferences.activity
          : 'Browsing';
      final result = await ActivityAwareDiagnosticsService()
          .collectForActivity(activity: activity)
          .timeout(const Duration(seconds: 55));

      AndroidPublicEgressCheck? egress;
      try {
        egress = await AndroidNetworkProbeService()
            .checkPublicEgress()
            .timeout(const Duration(seconds: 12));
      } catch (error) {
        debugPrint('Public egress check unavailable: $error');
      }

      if (!mounted) return;
      setState(() {
        _latestDiagnostics = result;
        _latestEgressCheck = egress;
        _lastRefresh = DateTime.now();
      });
      _showMessage(
        'Device diagnostics completed. Public probe results are separate from gateway-agent health.',
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _diagnosticsFailure = 'The device checks could not complete. Check your internet connection and try again.');
      _showMessage('Network diagnostics could not complete. Check your internet connection and try again.', isError: true);
    } finally {
      if (mounted) setState(() => _diagnosticsRunning = false);
    }
  }

  void _applyConfirmedDisconnectedState() {
    if (!mounted) return;
    setState(() {
      _hasLiveTunnelStatus = true;
      _liveTunnelActive = false;
      _liveReceivedBytes = null;
      _liveSentBytes = null;
      _recordTrafficCounters(
        nativeVpnAvailable: true,
        tunnelActive: false,
        receivedBytes: null,
        sentBytes: null,
      );
      _syncNativeTrafficPolling(false);
      if (_pendingTunnelState == false) {
        _connectionPhase = null;
        final confirmation = _pendingTunnelConfirmation;
        if (confirmation != null && !confirmation.isCompleted) {
          confirmation.complete();
        }
      }
    });
  }

  Future<void> _toggleConnection(_WebDashboardSnapshot snapshot) async {
    if (!_nativeVpnAvailable) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => const _BrowserVpnDialog(),
      );
      return;
    }
    if (_connectionActionBusy) return;

    setState(() {
      _connectionActionBusy = true;
      _pendingTunnelState = snapshot.tunnelActive != true;
      _pendingTunnelConfirmation = Completer<void>();
      _connectionPhase = _pendingTunnelState == true
          ? 'connecting'
          : 'disconnecting';
    });
    try {
      final service = WireGuardService.instance;
      var tunnelIsActive = snapshot.tunnelActive == true;

      if (_requiresStrictWindowsStatus) {
        // A null status is expected before the first tunnel has been created:
        // getStatusStrict() returns null when tunnelNames() does not yet list
        // `deglitch`. That means Disconnected, not a failed Windows request.
        // Only exceptions from the native broker/UAC/driver should abort here.
        final currentStatus = await service.getStatusStrict();
        _windowsStatusAccessRequested = true;
        final currentlyActive = currentStatus?.state == wg.TunnelState.up;

        // The dashboard opens without requesting elevation. If a tunnel was
        // already running, the first explicit click confirms that state and
        // updates the controls; a second click performs the disconnect.
        if (currentlyActive && snapshot.tunnelActive != true) {
          if (mounted) {
            setState(() {
              _hasLiveTunnelStatus = true;
              _liveTunnelActive = true;
              _pendingTunnelState = null;
              _pendingTunnelConfirmation = null;
              _connectionPhase = null;
            });
          }
          _showMessage(
            'DēGlitch is already running. Its status is now confirmed; use Disconnect VPN to stop it.',
          );
          unawaited(_refresh());
          return;
        }
        tunnelIsActive = currentlyActive;
      }

      if (tunnelIsActive) {
        await service.disconnect(
          strictStatus: _requiresStrictWindowsStatus,
        );
        _applyConfirmedDisconnectedState();
        if (_requiresStrictWindowsStatus) {
          final confirmedStatus = await service.getStatusStrict();
          // A null status means Windows no longer lists this tunnel. That is
          // an acceptable disconnected result after a successful stop.
          if (confirmedStatus?.state == wg.TunnelState.up) {
            throw StateError(
              'Windows still reports the DēGlitch tunnel as running.',
            );
          }
        }
        _showMessage('DēGlitch tunnel disconnected.');
      } else {
        // The six built-in local profiles are separate DēGlitch connection
        // identities for the same configured Singapore gateway. A Firestore
        // gateway record is not required to name one single clientProfileId.
        // Connect through the profile explicitly selected by the user.
        final profileId = snapshot.selectedServerId ??
            await service.getSelectedServerId();
        if (!DeGlitchServerCatalogue.containsId(profileId)) {
          throw StateError(
            'No valid local DēGlitch connection profile is selected. Open Servers and select one of the configured profiles.',
          );
        }
        await service.connectToServer(
          profileId,
          strictStatus: _requiresStrictWindowsStatus,
        );
        if (_requiresStrictWindowsStatus) {
          // `start()` may return before the native service is visible through
          // the status endpoint. Poll briefly for adapter confirmation rather
          // than treating the first null/down response as a failed start.
          wg.TunnelStatus? confirmedStatus;
          final confirmationDeadline = DateTime.now().add(
            const Duration(seconds: 10),
          );
          final confirmationCompleter = _pendingTunnelConfirmation;
          final streamConfirmation = confirmationCompleter?.future.then((_) => true) ??
              Future<bool>.value(false);
          final statusPolling = () async {
            do {
              if (confirmationCompleter?.isCompleted == true) return true;
              confirmedStatus = await service.getStatusStrict();
              if (confirmedStatus?.state == wg.TunnelState.up) {
                _onNativeTunnelStatusChanged(confirmedStatus!);
                return true;
              }
              await Future<void>.delayed(const Duration(milliseconds: 400));
            } while (DateTime.now().isBefore(confirmationDeadline) &&
                confirmationCompleter?.isCompleted != true);
            return confirmationCompleter?.isCompleted == true ||
                confirmedStatus?.state == wg.TunnelState.up;
          }();
          final confirmed = await Future.any<bool>([
            streamConfirmation,
            statusPolling,
          ]);
          if (!confirmed) {
            throw StateError(
              'Windows did not confirm that the DēGlitch tunnel is running. '
              'Check the DēGlitch connection driver, Windows permission and selected connection profile.',
            );
          }
          if (confirmedStatus?.state == wg.TunnelState.up) {
            _onNativeTunnelStatusChanged(confirmedStatus!);
          }
          _showMessage(
            'The DēGlitch secure connection is active on this Windows device. '
            'Server handshake and internet reachability are separate checks.',
          );
        } else {
          final confirmedStatus = await service.getStatus();
          if (confirmedStatus?.state == wg.TunnelState.up) {
            _onNativeTunnelStatusChanged(confirmedStatus!);
          }
          _showMessage('DēGlitch connection request sent.');
        }
      }
      unawaited(_refresh());
    } catch (error) {
      _showMessage('Could not update the DēGlitch connection. Check the desktop connection service permissions and try again.', isError: true);
      // Reconcile with the actual native state after a failed/ambiguous call.
      if (mounted) unawaited(_refresh());
    } finally {
      if (mounted) {
        setState(() {
          _connectionActionBusy = false;
          _pendingTunnelState = null;
          _pendingTunnelConfirmation = null;
          _connectionPhase = null;
        });
      }
    }
  }

  void _openAssistant() => context.go('/enduser-web/assistant');
  void _openServers() => context.go('/enduser-web/servers');
  void _openActivity() => context.go('/enduser-web/settings/activity-preferences');
  void _openDiagnostics() => context.go('/enduser-web/diagnostics');
  void _openHistory() => context.go('/enduser-web/history');

  Future<void> _openAssistantModal() async {
    await showDialog<void>(
      context: context,
      barrierColor: const Color(0x80071530),
      builder: (dialogContext) => _WebModalBackdrop(
        child: _WebAssistantQuickDialog(
          onOpenFullAssistant: () {
            Navigator.of(dialogContext).pop();
            _openAssistant();
          },
        ),
      ),
    );
  }

  Future<void> _openGatewayPicker(_WebDashboardSnapshot data) async {
    final service = WireGuardService.instance;
    final currentProfileId = data.selectedServerId ??
        await service.getSelectedServerId();
    if (!mounted) return;

    final selected = await showDialog<DeGlitchServer>(
      context: context,
      barrierColor: const Color(0x80071530),
      builder: (dialogContext) => _WebModalBackdrop(
        child: _WebConnectionProfilePickerDialog(
          profiles: DeGlitchServerCatalogue.servers,
          selectedProfileId: currentProfileId,
          activeProfileId: data.tunnelActive == true ? data.activeServerId : null,
          canConnect: _nativeVpnAvailable,
        ),
      ),
    );
    if (selected == null || !mounted) return;

    try {
      await service.selectServer(selected.id);
      await _refresh();
      _showMessage('Selected ${selected.name}. Connect when you are ready.');
    } catch (error) {
      _showMessage('Could not select ${selected.name}. Please refresh your connection profiles and try again.', isError: true);
    }
  }

  Future<void> _selectActivity(
    ConnectivityPreferences current,
    String activity,
  ) async {
    if (_activitySaveBusy || current.activity == activity) {
      return;
    }
    setState(() => _activitySaveBusy = true);
    try {
      await ConnectivityPreferencesService().save(
        current.copyWith(
          activity: activity,
          activityWasDeclared: true,
        ),
      );
      _showMessage('$activity profile saved.');
      await _refresh();
    } catch (error) {
      _showMessage('The activity was saved on this device, but account sync is unavailable. Check your account connection and try again.', isError: true);
      await _refresh();
    } finally {
      if (mounted) setState(() => _activitySaveBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_WebDashboardSnapshot>(
      future: _snapshotFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done && !snapshot.hasData) {
          return const WebDashboardShimmer();
        }
        final loadedData = snapshot.data ?? _WebDashboardSnapshot.empty(
          nativeVpnAvailable: _nativeVpnAvailable,
        );
        final data = loadedData.copyWith(
          catalogue: _latestCatalogue ?? loadedData.catalogue,
          hasLiveTunnelStatus: _hasLiveTunnelStatus,
          liveTunnelActive: _liveTunnelActive,
          liveReceivedBytes: _liveReceivedBytes,
          liveSentBytes: _liveSentBytes,
          liveActiveServerId: WireGuardService.instance.activeServerIdNotifier.value,
        );
        final routeGateway = _gatewayForCurrentRoute(data) ??
            _singlePublishedGateway(data);
        final rankedGateway = _bestGateway(data);
        final localActiveProfile = data.tunnelActive == true
            ? _localProfileForRoute(data)
            : null;
        final deviceRouteRecommendation =
            rankedGateway == null &&
            (routeGateway != null || localActiveProfile != null) &&
            data.tunnelActive == true &&
            _hasFreshSuccessfulDevicePathTest();
        final recommendedGateway = rankedGateway ??
            (deviceRouteRecommendation ? routeGateway : null);
        final measuredGateway = routeGateway ??
            recommendedGateway ??
            _bestObservedGateway(data);

        return RefreshIndicator(
          onRefresh: _refresh,
          color: _blue,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final viewportWidth = MediaQuery.sizeOf(context).width;
              final horizontal = viewportWidth <= 820
                  ? 14.0
                  : viewportWidth <= 1160
                      ? 22.0
                      : 30.0;
              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(horizontal, 18, horizontal, 38),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1840),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _pageHeader(context, constraints.maxWidth),
                        const Gap(18),
                        _connectionHero(context, data),
                        const Gap(15),
                        _metricsGrid(measuredGateway),
                        const Gap(12),
                        GatewayQualityPanel(
                          selectedEndpointId: measuredGateway?.endpointId,
                          compact: true,
                          showRunButton: true,
                        ),
                        if (_latestDiagnostics != null || _diagnosticsFailure != null) ...[
                          const Gap(9),
                          _dashboardDiagnosticsSummary(),
                        ],
                        const Gap(15),
                        _primaryContentGrid(
                          context,
                          data,
                          measuredGateway,
                          routeGateway,
                          recommendedGateway,
                          deviceRouteRecommendation,
                          localActiveProfile,
                          viewportWidth,
                        ),
                        const Gap(15),
                        _secondaryContentGrid(context, data, viewportWidth),
                        const Gap(15),
                        _recentActivityCard(context),
                        const Gap(18),
                        Center(
                          child: DgText(
                            'Measurements come from native tunnel counters, an on-demand public-path test or a fresh gateway observation. Public probes are not gateway-agent measurements.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 10,
                              height: 1.5,
                              color: Color(0xFF98A7BF),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _pageHeader(BuildContext context, double width) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 18
            ? 'Good afternoon'
            : 'Good evening';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DgText(
                'NETWORK CONTROL CENTER',
                style: TextStyle(
                  color: Color(0xFF7B91B8),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
              Gap(7),
              DgText(
                'Your connection, in control.',
                style: TextStyle(
                  color: _navy,
                  fontSize: 26,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.9,
                ),
              ),
              Gap(5),
              DgText(
                'A clear view of your device, encrypted route and network health.',
                style: TextStyle(color: _muted, fontSize: 12, height: 1.45),
              ),
            ],
          ),
        ),
        if (width >= 650)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              if (_deviceDiagnosticsAvailable)
                OutlinedButton.icon(
                  onPressed: _diagnosticsRunning ? null : _runDashboardDiagnostics,
                  icon: _diagnosticsRunning
                      ? const SizedBox(
                          width: 13,
                          height: 13,
                          child: SpinKitChasingDots(
                            color: _blue,
                            size: 20,
                          ),
                        )
                      : const Icon(Icons.monitor_heart_outlined, size: 15),
                  label: DgText(_diagnosticsRunning ? 'Testing…' : 'Run diagnostics'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _blue,
                    side: const BorderSide(color: _line),
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
                    textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                  ),
                ),
              const Icon(Icons.circle, color: _green, size: 7),
              DgText(
                'Workspace · Updated ${_formatClock(_lastRefresh)}',
                style: const TextStyle(color: _muted, fontSize: 10),
              ),
              IconButton(
                tooltip: DgUiText.translate(context, 'Refresh dashboard'),
                onPressed: _refresh,
                icon: const Icon(Icons.refresh_rounded, color: _muted, size: 19),
              ),
            ],
          ),
      ],
    );
  }

  Widget _connectionHero(BuildContext context, _WebDashboardSnapshot data) {
    final isWebOnly = !data.nativeVpnAvailable;
    final isActive = data.tunnelActive == true;
    final statusLabel = isWebOnly
        ? 'WEB WORKSPACE'
        : _connectionPhase == 'connecting'
            ? 'CONNECTING'
            : _connectionPhase == 'disconnecting'
                ? 'DISCONNECTING'
                : data.tunnelActive == null
                    ? 'STATUS UNAVAILABLE'
                    : isActive
                        ? 'PROTECTED'
                        : 'DISCONNECTED';
    final statusColor = isActive && _connectionPhase != 'disconnecting'
        ? const Color(0xFF8DF0C1)
        : isWebOnly
            ? const Color(0xFF9CDEFF)
            : const Color(0xFFFFD48B);
    final gateway = _gatewayForCurrentRoute(data) ?? _bestGateway(data);
    final currentProfile =
        _serverFor(data.activeServerId ?? data.selectedServerId);
    final gatewayName = gateway?.displayName ??
        currentProfile?.country ??
        'Not reported';
    final activity = data.preferences.activity;
    final egressObservedAt = _latestEgressCheck?.checkedAtUtc;
    final egressIsFresh = egressObservedAt != null &&
        !DateTime.now().toUtc().difference(egressObservedAt).isNegative &&
        DateTime.now().toUtc().difference(egressObservedAt) <=
            const Duration(minutes: 5);
    final observedEgressIp = egressIsFresh
        ? (_latestEgressCheck?.ipv4 ?? _latestEgressCheck?.ipv6)
        : null;
    final configuredEgressIp = gateway?.expectedEgressIpv4s.isNotEmpty == true
        ? gateway!.expectedEgressIpv4s.first
        : gateway?.expectedEgressIpv6s.isNotEmpty == true
            ? gateway!.expectedEgressIpv6s.first
            : 'Not reported';
    final hasObservedTunnelEgress = isActive && observedEgressIp != null;
    final exitIp = hasObservedTunnelEgress ? observedEgressIp! : configuredEgressIp;
    final exitIpLabel = hasObservedTunnelEgress ? 'Observed exit IP' : 'Configured exit IP';

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF14285E), Color(0xFF1A397B), Color(0xFF11245A)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x2B183779),
                    blurRadius: 42,
                    offset: Offset(0, 18),
                  ),
                ],
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: const _HeroBackdropPainter()),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 320),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 25, 28, 23),
              child: LayoutBuilder(
              builder: (context, constraints) {
                final narrow = constraints.maxWidth < 900;
                final left = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedBuilder(
                          animation: _routeAnimation,
                          builder: (context, child) {
                            final pulse = .78 + .22 * math.sin(_routeAnimation.value * math.pi * 2);
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                              decoration: BoxDecoration(
                                color: isActive && _connectionPhase != 'disconnecting'
                                    ? const Color(0x242BD28E)
                                    : const Color(0x24E9A43A),
                                border: Border.all(
                                  color: isActive && _connectionPhase != 'disconnecting'
                                      ? const Color(0x4D4CE2A6)
                                      : const Color(0x66E9A43A),
                                ),
                                borderRadius: BorderRadius.circular(30),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Transform.scale(
                                    scale: pulse,
                                    child: Icon(Icons.circle, size: 7, color: statusColor),
                                  ),
                                  const Gap(7),
                                  DgText(
                                    statusLabel,
                                    style: TextStyle(
                                      color: statusColor,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        const Gap(10),
                        const Flexible(
                          child: DgText(
                            'DĒGLITCH ENCRYPTED ROUTE',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Color(0xFF9DB1D6),
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Gap(15),
                    DgText(
                      isWebOnly
                          ? 'Your connectivity workspace is ready.'
                          : _connectionPhase == 'connecting'
                              ? 'Establishing your secure connection…'
                              : _connectionPhase == 'disconnecting'
                                  ? 'Disconnecting your secure route…'
                                  : isActive
                                      ? 'Your traffic is protected.'
                                      : 'Connect through DēGlitch.',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        height: 1.18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.8,
                      ),
                    ),
                    const Gap(8),
                    DgText(
                      isWebOnly
                          ? 'Manage gateways, activity priorities and connection insights. Device-level VPN control runs in the supported DēGlitch app.'
                          : _connectionPhase == 'connecting'
                              ? 'Waiting for the native VPN service to confirm the tunnel.'
                              : _connectionPhase == 'disconnecting'
                                  ? 'Waiting for the native VPN service to confirm the tunnel has stopped.'
                                  : isActive
                                      ? 'Your device is using a DēGlitch encrypted route. Tunnel state and internet availability are measured separately.'
                                      : 'Choose a connection profile and connect when you are ready.',
                      style: const TextStyle(
                        color: Color(0xFFB2C5E6),
                        fontSize: 12,
                        height: 1.55,
                      ),
                    ),
                    const Gap(17),
                    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: _historyStream,
                      builder: (context, historySnapshot) {
                        Map<String, dynamic>? activeRecord;
                        final historyDocuments = historySnapshot.data?.docs;
                        if (historyDocuments != null) {
                          for (final document in historyDocuments) {
                            final record = document.data();
                            if (record['status'] == 'active') {
                              activeRecord = record;
                              break;
                            }
                          }
                        }
                        final started = activeRecord == null
                            ? null
                            : _historyDate(activeRecord);
                        return AnimatedBuilder(
                          animation: _routeAnimation,
                          builder: (context, child) {
                            final session = historySnapshot.hasError
                                ? 'Unavailable'
                                : started == null
                                    ? 'Not reported'
                                    : _formatDuration(
                                        DateTime.now().difference(started),
                                      );
                            return Wrap(
                              spacing: 18,
                              runSpacing: 10,
                              children: [
                                _heroMeta(
                                  Icons.public_rounded,
                                  'Gateway',
                                  gatewayName,
                                ),
                                _heroMeta(
                                  Icons.vpn_key_rounded,
                                  'Profile',
                                  currentProfile?.name ?? 'Not selected',
                                ),
                                _heroMeta(
                                  Icons.schedule_rounded,
                                  'Session',
                                  session,
                                ),
                                _heroMeta(
                                  Icons.language_rounded,
                                  exitIpLabel,
                                  exitIp,
                                ),
                              ],
                            );
                          },
                        );
                      },
                    ),
                    const Gap(18),
                    Wrap(
                      spacing: 9,
                      runSpacing: 9,
                      children: [
                        FilledButton.icon(
                          onPressed: _connectionActionBusy
                              ? null
                              : () => _toggleConnection(data),
                          icon: _connectionPhase != null
                              ? const SizedBox(
                                  width: 15,
                                  height: 15,
                                  child: SpinKitChasingDots(
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                )
                              : Icon(
                                  isActive
                                      ? Icons.power_settings_new_rounded
                                      : Icons.shield_rounded,
                                  size: 16,
                                ),
                          label: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 180),
                            child: DgText(
                              _connectionPhase == 'connecting'
                                  ? 'Connecting…'
                                  : _connectionPhase == 'disconnecting'
                                      ? 'Disconnecting…'
                                      : isActive
                                          ? 'Disconnect VPN'
                                          : 'Connect VPN',
                              key: ValueKey<String>(
                                _connectionPhase ??
                                    (isActive ? 'disconnect' : 'connect'),
                              ),
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: _connectionPhase == 'connecting'
                                ? _deep
                                : isActive
                                ? const Color(0xFFCB4D59)
                                : _deep,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: const Color(0xFFB8C1D1),
                            disabledForegroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(9),
                            ),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _openGatewayPicker(data),
                          icon: const Icon(Icons.swap_horiz_rounded, size: 17),
                          label: const DgText('Change profile'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFE7F2FF),
                            side: const BorderSide(color: Color(0x55FFFFFF)),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                          ),
                        ),
                      ],
                    ),
                    const Gap(10),
                    DgText(
                      isWebOnly
                          ? 'Browser workspace · VPN connect/disconnect is performed on a supported device.'
                          : isActive
                              ? 'Connection status is reported by the native tunnel service.'
                              : 'No active DēGlitch tunnel is currently reported by this device.',
                      style: const TextStyle(color: Color(0xFF9FB5DA), fontSize: 9, height: 1.4),
                    ),
                    if (data.tunnelStatusError != null && !isWebOnly) ...[
                      const Gap(7),
                      DgText(
                        'Tunnel status could not be refreshed: ${data.tunnelStatusError}',
                        style: const TextStyle(color: Color(0xFFFFD48B), fontSize: 9),
                      ),
                    ],
                  ],
                );
                final route = _routeVisual(gatewayName, gateway, isActive, isWebOnly);
                if (narrow) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [left, const Gap(25), route],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(flex: 8, child: left),
                    const Gap(24),
                    Expanded(flex: 10, child: route),
                  ],
                );
              },
            ),
          ),
          ),
        ],
      ),
    );
  }

  Widget _heroMeta(IconData icon, String label, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: const Color(0xFF9DB2D6), size: 14),
        const Gap(6),
        DgText('$label ', style: const TextStyle(color: Color(0xFF9DB2D6), fontSize: 10)),
        DgText(
          value,
          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

  Widget _routeVisual(
    String? gatewayName,
    GatewayCatalogueEntry? gateway,
    bool active,
    bool isWebOnly,
  ) {
    final latency = gateway?.isHealthFresh() == true && gateway?.latencyMs != null
        ? '${gateway!.latencyMs!.toStringAsFixed(0)} ms'
        : 'Not reported';
    return Padding(
      padding: const EdgeInsets.fromLTRB(7, 15, 7, 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              DgText(
                'ENCRYPTED ROUTE',
                style: TextStyle(
                  color: Color(0xFF90A8D0),
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
              Spacer(),
              DgText(
                'DEVICE → GATEWAY → INTERNET',
                style: TextStyle(
                  color: Color(0xFF9CC8EF),
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const Gap(9),
          AnimatedBuilder(
            animation: _routeAnimation,
            builder: (context, child) => SizedBox(
              height: 145,
              width: double.infinity,
              child: CustomPaint(
                painter: _RoutePathPainter(
                  progress: _routeAnimation.value,
                  active: active,
                ),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: _routeLabel('This device', 'Desktop device · Local'),
              ),
              Expanded(
                child: _routeLabel(
                  gatewayName ?? 'Gateway unavailable',
                  'Exit gateway · $latency',
                  centered: true,
                ),
              ),
              Expanded(
                child: _routeLabel(
                  'Internet',
                  'Traffic exits through DēGlitch',
                  right: true,
                ),
              ),
            ],
          ),
          const Gap(16),
          const Divider(color: Color(0x26FFFFFF), height: 1),
          const Gap(12),
          StreamBuilder<DgSecurityPrivacySettings>(
            stream: _securitySettingsStream,
            builder: (context, snapshot) {
              final settings = snapshot.data ?? const DgSecurityPrivacySettings();
              return Row(
                children: [
                  Expanded(
                    child: _RouteFootValue(
                      label: 'ROUTE',
                      value: active ? 'DēGlitch Secure' : isWebOnly ? 'Web workspace' : 'Not active',
                    ),
                  ),
                  Expanded(
                    child: _RouteFootValue(
                      label: 'TRAFFIC PROTECTION',
                      value: active ? 'Encrypted' : isWebOnly ? 'Device managed' : 'Inactive',
                    ),
                  ),
                  Expanded(
                    child: _RouteFootValue(
                      label: 'DNS',
                      value: settings.secureDnsPreference ? 'Preference on' : 'Off',
                      alignEnd: true,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _routeLabel(
    String title,
    String subtitle, {
    bool centered = false,
    bool right = false,
  }) {
    return Column(
      crossAxisAlignment: right
          ? CrossAxisAlignment.end
          : centered
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
      children: [
        DgText(
          title,
          textAlign: centered ? TextAlign.center : right ? TextAlign.end : TextAlign.start,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Color(0xFFFFFFFF),
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        const Gap(4),
        DgText(
          subtitle,
          textAlign: centered ? TextAlign.center : right ? TextAlign.end : TextAlign.start,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Color(0xFF9EB3D7), fontSize: 9),
        ),
      ],
    );
  }

  Widget _metricsGrid(GatewayCatalogueEntry? gateway) {
    final now = DateTime.now().toUtc();
    final gatewayFresh = gateway?.isHealthFresh(now: now) == true;
    final diagnostic = _latestDiagnostics;
    final diagnosticFresh = diagnostic != null &&
        !now.difference(diagnostic.completedAtUtc).isNegative &&
        now.difference(diagnostic.completedAtUtc) <= const Duration(minutes: 5);
    final gatewayObservedAt = gateway?.healthObservedAt?.toLocal();
    final deviceObservedAt = diagnostic?.completedAtUtc.toLocal();
    final nativeCountersFresh = _previousTrafficSampleAt != null &&
        !now.difference(_previousTrafficSampleAt!).isNegative &&
        now.difference(_previousTrafficSampleAt!) <= const Duration(seconds: 6) &&
        _receiveMbps != null;
    // Aggregate the two native counter directions for the primary throughput
    // figure. RX and TX remain visible separately in the source line.
    final liveTunnelThroughput = nativeCountersFresh
        ? (_receiveMbps ?? 0) + (_sendMbps ?? 0)
        : null;

    double? chooseMetric(double? gatewayValue, double? deviceValue) {
      if (gatewayFresh && gatewayValue != null) return gatewayValue;
      if (diagnosticFresh) return deviceValue;
      return null;
    }

    String sourceFoot({
      required double? gatewayValue,
      required double? deviceValue,
      required String deviceSource,
    }) {
      if (gatewayFresh && gatewayValue != null) {
        return 'Gateway agent · ${_formatClock(gatewayObservedAt!)}';
      }
      if (diagnosticFresh && deviceValue != null) {
        return '$deviceSource · ${_formatClock(deviceObservedAt!)}';
      }
      if (_diagnosticsRunning) return 'Device test running…';
      if (gatewayFresh) return 'Gateway did not report this value';
      return _deviceDiagnosticsAvailable
          ? 'Run diagnostics for a current result'
          : 'No fresh measurement';
    }

    final latency = chooseMetric(gateway?.latencyMs, diagnostic?.udpRttMedianMs);
    final packetLoss = chooseMetric(
      gateway?.packetLossPercent,
      diagnostic?.udpProbeLossPct,
    );
    final jitter = chooseMetric(gateway?.jitterMs, diagnostic?.udpRttVariationMs);
    final throughput = liveTunnelThroughput ??
        chooseMetric(
          gateway?.throughputMbps,
          diagnostic?.downloadMbps ?? diagnostic?.uploadMbps,
        );

    String networkHealthValue() {
      if (diagnosticFresh && diagnostic != null) {
        final window = diagnostic.baseWindow;
        final reachable = window.tcpConnected || window.httpsStatusCode == 204;
        final dnsOk = window.dnsQueriesSucceeded > 0;
        if (reachable && dnsOk) return 'Reachable';
        if (reachable || dnsOk) return 'Partial';
        return 'Unavailable';
      }
      if (gatewayFresh) {
        switch (gateway!.operationalStatus.toLowerCase()) {
          case 'online':
            return 'Online';
          case 'offline':
            return 'Offline';
          case 'degraded':
            return 'Degraded';
          default:
            return 'Unknown';
        }
      }
      return '—';
    }

    String networkHealthFoot() {
      if (diagnosticFresh && diagnostic != null) {
        final window = diagnostic.baseWindow;
        final https = window.httpsStatusCode?.toString() ?? '—';
        return 'DNS ${window.dnsQueriesSucceeded}/${window.dnsQueriesSent} · TCP ${window.tcpConnected ? 'OK' : 'No'} · HTTPS $https';
      }
      if (gatewayFresh) return 'Gateway operational status only';
      return _deviceDiagnosticsAvailable
          ? 'Run diagnostics · no invented health score'
          : 'No health status is published';
    }

    final throughputFoot = liveTunnelThroughput != null
        ? 'Live connection · RX ${_receiveMbps?.toStringAsFixed(2) ?? '—'} / TX ${_sendMbps?.toStringAsFixed(2) ?? '—'} Mbps'
        : gatewayFresh && gateway?.throughputMbps != null
            ? 'Gateway agent · ${_formatClock(gatewayObservedAt!)}'
            : diagnosticFresh
                ? 'Cloudflare · Down ${diagnostic?.downloadMbps?.toStringAsFixed(1) ?? '—'} / Up ${diagnostic?.uploadMbps?.toStringAsFixed(1) ?? '—'} Mbps'
                : sourceFoot(
                    gatewayValue: gateway?.throughputMbps,
                    deviceValue: diagnostic?.downloadMbps ?? diagnostic?.uploadMbps,
                    deviceSource: 'Cloudflare test',
                  );

    final items = <Widget>[
      _MetricCard(
        icon: Icons.schedule_rounded,
        label: 'Latency',
        value: latency == null ? '—' : _number(latency, suffix: ' ms', decimals: 1),
        foot: sourceFoot(
          gatewayValue: gateway?.latencyMs,
          deviceValue: diagnostic?.udpRttMedianMs,
          deviceSource: 'Median connection probe RTT',
        ),
        accent: _blue,
      ),
      _MetricCard(
        icon: Icons.network_check_rounded,
        label: 'Packet loss',
        value: packetLoss == null ? '—' : _number(packetLoss, suffix: '%', decimals: 2),
        foot: sourceFoot(
          gatewayValue: gateway?.packetLossPercent,
          deviceValue: diagnostic?.udpProbeLossPct,
          deviceSource: 'Connection probe request loss',
        ),
        accent: _sky,
      ),
      _MetricCard(
        icon: Icons.show_chart_rounded,
        label: 'Jitter',
        value: jitter == null ? '—' : _number(jitter, suffix: ' ms', decimals: 1),
        foot: sourceFoot(
          gatewayValue: gateway?.jitterMs,
          deviceValue: diagnostic?.udpRttVariationMs,
          deviceSource: 'Connection probe RTT variation',
        ),
        accent: const Color(0xFF8B78D7),
      ),
      _MetricCard(
        icon: Icons.speed_rounded,
        label: 'Throughput',
        value: throughput == null ? '—' : _number(throughput, suffix: ' Mbps', decimals: 1),
        foot: throughputFoot,
        accent: _green,
      ),
      _MetricCard(
        icon: Icons.health_and_safety_rounded,
        label: 'Network health',
        value: networkHealthValue(),
        foot: networkHealthFoot(),
        accent: _amber,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportWidth = MediaQuery.sizeOf(context).width;
        final columns = viewportWidth > 1160
            ? 5
            : viewportWidth > 820
                ? 3
                : 2;
        return GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: columns >= 5 ? 1.72 : 1.85,
          children: items,
        );
      },
    );
  }

  Widget _dashboardDiagnosticsSummary() {
    final result = _latestDiagnostics;
    final egress = _latestEgressCheck;
    if (result == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF4F3),
          border: Border.all(color: const Color(0xFFF5D4D1)),
          borderRadius: BorderRadius.circular(10),
        ),
        child: DgText(
          'The last device diagnostic could not complete: ${_diagnosticsFailure ?? 'Unknown error'}',
          style: const TextStyle(color: Color(0xFF9C4540), fontSize: 10),
        ),
      );
    }

    final age = DateTime.now().toUtc().difference(result.completedAtUtc);
    final ageText = age.inSeconds < 60
        ? '${age.inSeconds}s ago'
        : '${age.inMinutes}m ago';
    final publicIp = egress?.ipv4 ?? egress?.ipv6;
    final warningCount = result.warnings.length;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFEDF6FF),
        border: Border.all(color: const Color(0xFFD8E9FA)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Wrap(
        spacing: 15,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Icon(Icons.verified_outlined, color: _blue, size: 15),
          DgText('Device test completed · $ageText', style: const TextStyle(color: _navy, fontSize: 10, fontWeight: FontWeight.w700)),
          DgText('DNS ${result.baseWindow.dnsQueriesSucceeded}/${result.baseWindow.dnsQueriesSent}', style: const TextStyle(color: _muted, fontSize: 10)),
          DgText('STUN ${result.udpProbeResponses}/${result.udpProbeAttempts}', style: const TextStyle(color: _muted, fontSize: 10)),
          DgText('Cloudflare ${result.downloadMbps?.toStringAsFixed(1) ?? '—'} / ${result.uploadMbps?.toStringAsFixed(1) ?? '—'} Mbps', style: const TextStyle(color: _muted, fontSize: 10)),
          if (publicIp != null) DgText('Observed public IP $publicIp', style: const TextStyle(color: _muted, fontSize: 10)),
          if (warningCount > 0) DgText('$warningCount test warning(s)', style: const TextStyle(color: Color(0xFF986A1C), fontSize: 10, fontWeight: FontWeight.w700)),
          TextButton(
            onPressed: _openDiagnostics,
            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 5), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
            child: const DgText('View details', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _primaryContentGrid(
    BuildContext context,
    _WebDashboardSnapshot data,
    GatewayCatalogueEntry? measuredGateway,
    GatewayCatalogueEntry? routeGateway,
    GatewayCatalogueEntry? recommendedGateway,
    bool deviceRouteRecommendation,
    DeGlitchServer? localActiveProfile,
    double maxWidth,
  ) {
    final traffic = _trafficCard(data, measuredGateway);
    final gateway = _gatewayCard(
      context,
      data,
      routeGateway,
      recommendedGateway,
      deviceRouteRecommendation,
      localActiveProfile,
    );
    if (maxWidth <= 820) {
      return Column(children: [traffic, const Gap(14), gateway]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 14, child: traffic),
        const Gap(14),
        Expanded(flex: 9, child: gateway),
      ],
    );
  }

  Widget _trafficCard(
    _WebDashboardSnapshot data,
    GatewayCatalogueEntry? gateway,
  ) {
    final browserMode = !data.nativeVpnAvailable;
    final throughputGateway = _bestThroughputGateway(data) ?? gateway;
    final freshGatewayThroughput = browserMode &&
        throughputGateway?.isHealthFresh() == true &&
        throughputGateway?.throughputMbps != null;
    final hasNativeTraffic = data.nativeVpnAvailable && data.tunnelActive == true;
    final gatewaySampleCount = _trafficSamples
        .where((sample) => sample.gatewayMbps != null)
        .length;
    final nativeSampleCount = _trafficSamples
        .where((sample) => sample.receiveMbps != null && sample.sendMbps != null)
        .length;
    final hasGatewayTraffic = freshGatewayThroughput && gatewaySampleCount > 0;
    final hasTraffic = browserMode ? hasGatewayTraffic : hasNativeTraffic;
    final hasChartHistory = browserMode
        ? gatewaySampleCount >= 2
        : nativeSampleCount >= 2;
    final down = browserMode
        ? freshGatewayThroughput
            ? _number(throughputGateway!.throughputMbps, suffix: ' Mbps', decimals: 1)
            : '—'
        : _receiveMbps == null
            ? '—'
            : '${_receiveMbps!.toStringAsFixed(2)} Mbps';
    final up = browserMode
        ? 'Not reported'
        : _sendMbps == null
            ? '—'
            : '${_sendMbps!.toStringAsFixed(2)} Mbps';
    final routed = data.receivedBytes == null || data.sentBytes == null
        ? 'Not reported'
        : _formatBytes(data.receivedBytes! + data.sentBytes!);

    return _WebCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _WebCardHeading(
            title: 'Traffic flow',
            subtitle: 'See how data moves through your protected connection.',
            tag: 'LAST 60 MIN',
          ),
          const Gap(14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DgText(down, style: const TextStyle(color: _navy, fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -.8)),
                    const Gap(3),
                    DgText(
                      browserMode ? 'Gateway throughput' : 'Download rate',
                      style: const TextStyle(color: _muted, fontSize: 9),
                    ),
                  ],
                ),
              ),
              Container(width: 1, height: 34, color: _line),
              const Gap(15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DgText(
                      up,
                      style: TextStyle(
                        color: browserMode ? _muted : _navy,
                        fontSize: browserMode ? 12 : 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.5,
                      ),
                    ),
                    const Gap(3),
                    DgText(
                      browserMode ? 'Upload not published' : 'Upload rate',
                      style: const TextStyle(color: _muted, fontSize: 9),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Gap(12),
          SizedBox(
            height: 138,
            width: double.infinity,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _TrafficFlowPainter(
                      samples: List<_TrafficSample>.unmodifiable(_trafficSamples),
                      gatewayMode: browserMode,
                    ),
                  ),
                ),
                if (!hasTraffic || !hasChartHistory)
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(.92),
                        border: Border.all(color: _line),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: DgText(
                        browserMode
                            ? freshGatewayThroughput
                                ? 'Fresh gateway throughput received · collecting more observations for the chart.'
                                : 'Waiting for a fresh gateway throughput observation from the DēGlitch server.'
                            : data.tunnelActive == true
                                ? 'Collecting live tunnel-counter samples from this device.'
                                : 'Connect DēGlitch to begin collecting live tunnel-counter samples.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: _muted, fontSize: 9, height: 1.4),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 5),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _ChartTimeLabel('60 min ago'),
                _ChartTimeLabel('45 min'),
                _ChartTimeLabel('30 min'),
                _ChartTimeLabel('15 min'),
                _ChartTimeLabel('Now'),
              ],
            ),
          ),
          const Gap(12),
          Row(
            children: browserMode
                ? const [
                    _ChartLegend(color: _blue, label: 'Gateway-reported throughput'),
                  ]
                : const [
                    _ChartLegend(color: _blue, label: 'Download'),
              Gap(15),
                    _ChartLegend(color: Color(0xFF8ECDF6), label: 'Upload'),
                  ],
          ),
          const Gap(12),
          Container(
            padding: const EdgeInsets.only(top: 11),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Color(0xFFF0F4F9))),
            ),
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _historyStream,
              builder: (context, historySnapshot) {
                final records = historySnapshot.data?.docs
                        .map((document) => document.data())
                        .toList() ??
                    const <Map<String, dynamic>>[];
                Map<String, dynamic>? activeRecord;
                for (final record in records) {
                  if (record['status'] == 'active') {
                    activeRecord = record;
                    break;
                  }
                }
                final started = activeRecord == null
                    ? null
                    : _historyDate(activeRecord);
                final uptime = started == null
                    ? '—'
                    : _formatDuration(DateTime.now().difference(started));
                final cutoff = DateTime.now().subtract(const Duration(hours: 1));
                final recent = records.where((record) {
                  final date = _historyDate(record);
                  return date != null && !date.isBefore(cutoff);
                }).toList()
                  ..sort((a, b) =>
                      (_historyDate(b) ?? DateTime(0)).compareTo(
                        _historyDate(a) ?? DateTime(0),
                      ));
                var routeChanges = 0;
                String? previousServer;
                for (final record in recent.reversed) {
                  final server = record['serverId'] is String
                      ? record['serverId'] as String
                      : record['serverName'] is String
                          ? record['serverName'] as String
                          : null;
                  if (server == null || server.isEmpty) continue;
                  if (previousServer != null && previousServer != server) {
                    routeChanges++;
                  }
                  previousServer = server;
                }
                return Wrap(
                  spacing: 18,
                  runSpacing: 8,
                  children: [
                    _TrafficFoot(label: 'Data routed', value: routed),
                    _TrafficFoot(
                      label: 'Session uptime',
                      value: historySnapshot.hasError ? 'Unavailable' : uptime,
                    ),
                    _TrafficFoot(
                      label: 'Route changes · 60 min',
                      value: historySnapshot.hasError ? 'Unavailable' : '$routeChanges',
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _gatewayCard(
    BuildContext context,
    _WebDashboardSnapshot data,
    GatewayCatalogueEntry? routeGateway,
    GatewayCatalogueEntry? recommendedGateway,
    bool deviceRouteRecommendation,
    DeGlitchServer? localActiveProfile,
  ) {
    final candidates = (data.catalogue?.endpoints ?? const <GatewayCatalogueEntry>[])
        .where((entry) => entry.isRankable())
        .toList()
      ..sort((a, b) => (a.latencyMs ?? 1e9).compareTo(b.latencyMs ?? 1e9));
    final feature = recommendedGateway ?? routeGateway;

    return _WebCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _WebCardHeading(
            title: 'Recommended gateway',
            subtitle: deviceRouteRecommendation
                ? 'Recent connection checks passed on your active route.'
                : recommendedGateway != null
                    ? 'Best measured match for your current activity.'
                    : feature != null || localActiveProfile != null
                        ? 'Your current route · run diagnostics to refresh its quality evidence.'
                        : 'Best match for your current activity.',
            tag: deviceRouteRecommendation
                ? 'RECOMMENDED'
                : recommendedGateway != null
                    ? 'SMART PICK'
                    : feature != null || localActiveProfile != null
                        ? 'CURRENT ROUTE'
                        : 'NO FRESH DATA',
          ),
          const Gap(14),
          if (feature != null)
            _GatewayFeature(
              entry: feature,
              recommended: recommendedGateway != null &&
                  recommendedGateway != routeGateway,
              deviceValidated: deviceRouteRecommendation,
            )
          else if (localActiveProfile != null)
            _LocalRouteRecommendation(
              profile: localActiveProfile,
              validated: deviceRouteRecommendation,
              diagnostics: _latestDiagnostics,
            )
          else
            const _UnavailablePanel(
              icon: Icons.public_off_rounded,
              title: 'No current gateway recommendation',
              message: 'Connect using a configured profile and run diagnostics. A comparative recommendation also requires fresh gateway health observations.',
            ),
          if (candidates.where((entry) => entry.endpointId != feature?.endpointId).isNotEmpty) ...[
            const Gap(9),
            for (final entry in candidates.where((entry) => entry.endpointId != feature?.endpointId).take(3))
              _GatewayRow(entry: entry),
          ],
          const Gap(10),
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 12,
              runSpacing: 5,
              children: [
                TextButton.icon(
                  onPressed: () => _openGatewayPicker(data),
                  icon: const Icon(Icons.swap_horiz_rounded, size: 15),
                  label: const DgText('Choose profile'),
                ),
                TextButton.icon(
                  onPressed: _openServers,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 15),
                  label: const DgText('Explore all gateways'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _secondaryContentGrid(
    BuildContext context,
    _WebDashboardSnapshot data,
    double maxWidth,
  ) {
    final activity = _activityCard(context, data);
    final assistant = _assistantCard(context);
    final protection = _protectionCard(data);
    if (maxWidth <= 820) {
      return Column(
        children: [
          activity,
          const Gap(14),
          assistant,
          const Gap(14),
          protection,
        ],
      );
    }
    if (maxWidth <= 1160) {
      return Column(
        children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: activity),
            const Gap(14),
            Expanded(child: assistant),
          ]),
          const Gap(14),
          protection,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: activity),
        const Gap(14),
        Expanded(child: assistant),
        const Gap(14),
        Expanded(child: protection),
      ],
    );
  }

  Widget _activityCard(BuildContext context, _WebDashboardSnapshot data) {
    final selected = data.preferences.activity;
    const activities = [
      ('Gaming', Icons.sports_esports_rounded, 'Low latency'),
      ('Video Call', Icons.video_call_rounded, 'Stability'),
      ('Streaming', Icons.play_circle_outline_rounded, 'Throughput'),
      ('Studying', Icons.menu_book_rounded, 'Reliability'),
    ];
    return _WebCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _WebCardHeading(
            title: 'Activity profile',
            subtitle: 'Prioritize the connection for what you are doing.',
            tag: 'USER CONTROL',
          ),
          const Gap(14),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth < 340
                  ? (constraints.maxWidth - 7) / 2
                  : (constraints.maxWidth - 21) / 4;
              return Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  for (final activity in activities)
                    SizedBox(
                      width: width,
                      child: _ActivityChip(
                        name: activity.$1,
                        icon: activity.$2,
                        priority: activity.$3,
                        selected: selected == activity.$1,
                        onTap: _activitySaveBusy
                            ? () {}
                            : () => _selectActivity(data.preferences, activity.$1),
                      ),
                    ),
                ],
              );
            },
          ),
          const Gap(12),
          DgText(
            '$selected is selected. Recommendations can prioritize ${activities.firstWhere((item) => item.$1 == selected, orElse: () => activities.first).$3.toLowerCase()} when supporting measurements are available.',
            style: const TextStyle(color: _muted, fontSize: 10, height: 1.5),
          ),
          const Gap(6),
          Row(
            children: [
              if (_activitySaveBusy)
                const Padding(
                  padding: EdgeInsets.only(right: 7),
                  child: SizedBox(
                      width: 13,
                      height: 13,
                      child: SpinKitChasingDots(
                        color: _blue,
                        size: 30,
                      ),
                  ),
                ),
              TextButton(
                onPressed: _openActivity,
                child: const DgText('Manage activity priorities'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _assistantCard(BuildContext context) {
    return _WebCard(
      background: const Color(0xFFEDF7FF),
      borderColor: const Color(0xFFDCEBFA),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: [_sky, _blue]),
                  borderRadius: BorderRadius.all(Radius.circular(11)),
                ),
                child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 19),
              ),
              const Gap(9),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DgText('DēGlitch Assistant', style: TextStyle(color: _navy, fontSize: 12, fontWeight: FontWeight.w800)),
                    Gap(3),
                    DgText('Connectivity companion', style: TextStyle(color: _muted, fontSize: 9)),
                  ],
                ),
              ),
              const _SmallTag('AI ASSISTANT'),
            ],
          ),
          const Gap(13),
          const DgText(
            'Understand connection quality, compare gateways or interpret a diagnostic result.',
            style: TextStyle(color: Color(0xFF7182A4), fontSize: 10, height: 1.5),
          ),
          const Gap(12),
          InkWell(
            onTap: _openAssistantModal,
            borderRadius: BorderRadius.circular(9),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: const Color(0xFFE0EBF8)),
              ),
              child: const Row(
                children: [
                  Expanded(child: DgText('Why is my connection slow?', style: TextStyle(color: Color(0xFF536991), fontSize: 9))),
                  Icon(Icons.arrow_forward_rounded, color: _blue, size: 16),
                ],
              ),
            ),
          ),
          const Gap(6),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _openAssistant,
              icon: const Icon(Icons.chat_bubble_outline_rounded, size: 14),
              label: const DgText('Open AI assistant'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _protectionCard(_WebDashboardSnapshot data) {
    final tunnelText = !data.nativeVpnAvailable
        ? 'Managed on device'
        : data.tunnelActive == true
            ? 'Active'
            : data.tunnelActive == false
                ? 'Disconnected'
                : 'Unavailable';
    final tunnelColor = data.tunnelActive == true ? _green : _amber;
    return _WebCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _WebCardHeading(
            title: 'Protection checks',
            subtitle: 'Connection safeguards at a glance.',
            tag: 'LOCAL STATUS',
          ),
          const Gap(17),
          _StatusRow(
            icon: Icons.vpn_lock_rounded,
            label: 'Encrypted tunnel',
            value: tunnelText,
            color: tunnelColor,
          ),
          const Gap(13),
          StreamBuilder<DgSecurityPrivacySettings>(
            stream: _securitySettingsStream,
            builder: (context, snapshot) {
              final settings = snapshot.data ?? const DgSecurityPrivacySettings();
              return Column(
                children: [
                  _StatusRow(
                    icon: Icons.dns_rounded,
                    label: 'Protected DNS',
                    value: settings.secureDnsPreference ? 'Preference on' : 'Off',
                    color: settings.secureDnsPreference ? _green : _muted,
                  ),
                  const Gap(13),
                  _StatusRow(
                    icon: Icons.shield_outlined,
                    label: 'Kill switch',
                    value: settings.killSwitchPreference ? 'Preference on' : 'Off',
                    color: settings.killSwitchPreference ? _green : _muted,
                  ),
                ],
              );
            },
          ),
          const Gap(12),
          const DgText(
            'DNS and kill-switch values show saved preferences, not proof of operating-system enforcement. Device-level protection is verified separately where supported.',
            style: TextStyle(color: _muted, fontSize: 9, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _recentActivityCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(15),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0B244B82),
            blurRadius: 22,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _historyStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const _UnavailablePanel(
              icon: Icons.cloud_off_rounded,
              title: 'Connection history is unavailable',
              message: 'Check the account connection and Firestore permissions, then refresh this page.',
            );
          }
          final records = snapshot.data?.docs ??
              const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
          final events = records.take(3).map((document) {
            final data = document.data();
            final status = (data['status'] as String? ?? 'recorded').toLowerCase();
            final server = data['serverName'] is String &&
                    (data['serverName'] as String).trim().isNotEmpty
                ? (data['serverName'] as String).trim()
                : 'DēGlitch';
            final description = switch (status) {
              'active' => '$server · secure route established',
              'completed' || 'successful' => '$server · secure route completed',
              'interrupted' || 'issue' => '$server · connection ended with an issue',
              _ => '$server · connection activity recorded',
            };
            final date = _historyDate(data);
            return _ConnectionEventItem(
              time: date == null ? '—' : _formatClock(date.toLocal()),
              description: description,
              status: status,
            );
          }).toList();

          return Builder(
            builder: (context) {
              final viewportWidth = MediaQuery.sizeOf(context).width;
              final desktopEvents = viewportWidth > 1160;
              final tabletEvents = viewportWidth > 820 && viewportWidth <= 1160;
              final title = SizedBox(
                width: desktopEvents ? 170 : tabletEvents ? 145 : null,
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DgText(
                      'Connection activity',
                      style: TextStyle(color: _navy, fontSize: 11, fontWeight: FontWeight.w800),
                    ),
                    Gap(4),
                    DgText(
                      'Recent DēGlitch activity',
                      style: TextStyle(color: Color(0xFF92A0B8), fontSize: 9),
                    ),
                  ],
                ),
              );

              if (events.isEmpty) {
                final empty = const _ConnectionEventItem(
                  time: '—',
                  description: 'No connection sessions recorded yet',
                  status: 'empty',
                );
                if (viewportWidth > 820) {
                  return Row(children: [title, const Gap(12), Expanded(child: empty)]);
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [title, const Gap(12), empty],
                );
              }

              if (desktopEvents) {
                return Row(
                  children: [
                    title,
                    const Gap(12),
                    for (final event in events)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: event,
                        ),
                      ),
                  ],
                );
              }
              if (tabletEvents) {
                return Row(
                  children: [
                    title,
                    const Gap(12),
                    for (final event in events.take(2))
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: event,
                        ),
                      ),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  title,
                  const Gap(12),
                  for (final event in events) ...[
                    event,
                    if (event != events.last) const Gap(11),
                  ],
                ],
              );
            },
          );
        },
      ),
    );
  }

  DeGlitchServer? _localProfileForRoute(_WebDashboardSnapshot data) {
    final profileId = data.activeServerId ?? data.selectedServerId;
    if (profileId == null || !DeGlitchServerCatalogue.containsId(profileId)) {
      return null;
    }
    return DeGlitchServerCatalogue.byId(profileId);
  }

  GatewayCatalogueEntry? _gatewayForCurrentRoute(_WebDashboardSnapshot data) {
    final catalogue = data.catalogue;
    if (catalogue == null || catalogue.endpoints.isEmpty) return null;
    final profileId = data.activeServerId ?? data.selectedServerId;

    // Use an explicit mapping when the catalogue provides one. When profile
    // metadata is not yet available, the separately resolved single route
    // candidate remains displayable; it is never treated as proof of health.
    if (profileId != null && profileId.isNotEmpty) {
      for (final entry in catalogue.endpoints) {
        if (entry.clientProfileId == profileId) return entry;
      }
    }
    return _singlePublishedGateway(data);
  }

  GatewayCatalogueEntry? _singlePublishedGateway(_WebDashboardSnapshot data) {
    final catalogue = data.catalogue;
    if (catalogue == null || catalogue.endpoints.isEmpty) return null;
    return catalogue.independentGatewayCount == 1
        ? catalogue.endpoints.first
        : null;
  }

  /// A current-route recommendation is allowed only when the tunnel is
  /// adapter-confirmed active and a recent foreground test succeeded across
  /// DNS plus TCP/HTTPS and received at least one UDP probe response. This is
  /// a recommendation to keep the working route, not a comparative ranking
  /// of multiple gateways.
  bool _hasFreshSuccessfulDevicePathTest() {
    final result = _latestDiagnostics;
    if (result == null) return false;
    final age = DateTime.now().toUtc().difference(result.completedAtUtc);
    if (age.isNegative || age > const Duration(minutes: 5)) return false;
    final base = result.baseWindow;
    final dnsOk = base.dnsQueriesSucceeded > 0;
    final transportOk = base.tcpConnected || base.httpsStatusCode == 204;
    return dnsOk && transportOk && result.udpProbeResponses > 0;
  }

  GatewayCatalogueEntry? _bestGateway(_WebDashboardSnapshot data) {
    final eligible = (data.catalogue?.endpoints ?? const <GatewayCatalogueEntry>[])
        .where((entry) => entry.isRankable())
        .toList();
    // The shared recommendation already weighs the user's activity, network
    // profile and this device's own measurements.
    final recommendation = ServerRecommendationService.instance.current.value;
    if (recommendation != null &&
        recommendation.source != ServerRecommendationSource.fallback) {
      for (final entry
          in data.catalogue?.endpoints ?? const <GatewayCatalogueEntry>[]) {
        if (entry.endpointId == recommendation.server.endpointId) return entry;
      }
    }
    if (eligible.isEmpty) return null;
    double score(GatewayCatalogueEntry entry) =>
        GatewayServerSelectionService.score(
          activity: data.preferences.activity,
          medianMs: entry.latencyMs!,
          p95Ms: entry.latencyMs! + entry.jitterMs!,
          variationMs: entry.jitterMs!,
          lossPercent: entry.packetLossPercent!,
          preferLowLatency: data.preferences.preferLowLatency,
          preferStability: data.preferences.preferStability,
        );
    eligible.sort((a, b) => score(a).compareTo(score(b)));
    return eligible.first;
  }

  GatewayCatalogueEntry? _bestObservedGateway(_WebDashboardSnapshot data) {
    final observed = (data.catalogue?.endpoints ?? const <GatewayCatalogueEntry>[])
        .where((entry) => entry.isHealthFresh())
        .toList();
    if (observed.isEmpty) return null;
    observed.sort((a, b) {
      final aTime = a.healthObservedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bTime = b.healthObservedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bTime.compareTo(aTime);
    });
    return observed.first;
  }

  GatewayCatalogueEntry? _bestThroughputGateway(_WebDashboardSnapshot data) {
    final observed = (data.catalogue?.endpoints ?? const <GatewayCatalogueEntry>[])
        .where((entry) => entry.isHealthFresh() && entry.throughputMbps != null)
        .toList()
      ..sort((a, b) => (a.latencyMs ?? double.infinity)
          .compareTo(b.latencyMs ?? double.infinity));
    return observed.isEmpty ? null : observed.first;
  }

  DeGlitchServer? _serverFor(String? id) {
    if (id == null || !DeGlitchServerCatalogue.containsId(id)) return null;
    return DeGlitchServerCatalogue.byId(id);
  }

  String _number(double? value, {required String suffix, int decimals = 1}) {
    if (value == null || !value.isFinite || value < 0) return '—';
    return '${value.toStringAsFixed(decimals)}$suffix';
  }

  String _formatBytes(int? value) {
    if (value == null) return 'Not available';
    if (value < 1024) return '$value B';
    if (value < 1024 * 1024) return '${(value / 1024).toStringAsFixed(1)} KB';
    if (value < 1024 * 1024 * 1024) return '${(value / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(value / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  String _formatClock(DateTime value) {
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  DateTime? _historyDate(Map<String, dynamic> data) {
    final value = data['startedAt'] ?? data['startedAtClient'];
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  String _formatDuration(Duration duration) {
    if (duration.isNegative) return '—';
    final totalMinutes = duration.inMinutes;
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    final seconds = duration.inSeconds % 60;
    if (hours > 0) return '${hours}h ${minutes.toString().padLeft(2, '0')}m';
    if (totalMinutes > 0) return '${minutes}m ${seconds.toString().padLeft(2, '0')}s';
    return '${seconds}s';
  }
}

class _TrafficSample {
  const _TrafficSample({
    required this.at,
    this.receiveMbps,
    this.sendMbps,
    this.gatewayMbps,
  });

  final DateTime at;
  final double? receiveMbps;
  final double? sendMbps;
  final double? gatewayMbps;
}

class _RouteFootValue extends StatelessWidget {
  const _RouteFootValue({
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        DgText(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Color(0xFF90A8D0),
            fontSize: 7,
            fontWeight: FontWeight.w800,
            letterSpacing: .55,
          ),
        ),
        const Gap(4),
        DgText(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Color(0xFFE8F3FF),
            fontSize: 9,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _RoutePathPainter extends CustomPainter {
  const _RoutePathPainter({required this.progress, required this.active});
  final double progress;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    // Coordinates follow the source HTML's 660 × 170 route illustration.
    // Scale the complete diagram proportionally so the three route nodes and
    // packet animation remain recognisable at desktop, tablet and phone sizes.
    final scale = math.min(size.width / 660, size.height / 170).toDouble();
    final origin = Offset(
      (size.width - 660 * scale) / 2,
      (size.height - 170 * scale) / 2,
    );
    Offset point(double x, double y) => origin + Offset(x * scale, y * scale);

    final path = Path()
      ..moveTo(point(72, 82).dx, point(72, 82).dy)
      ..cubicTo(
        point(160, 15).dx,
        point(160, 15).dy,
        point(224, 148).dx,
        point(224, 148).dy,
        point(328, 82).dx,
        point(328, 82).dy,
      )
      ..cubicTo(
        point(485, 18).dx,
        point(485, 18).dy,
        point(584, 82).dx,
        point(584, 82).dy,
        point(584, 82).dx,
        point(584, 82).dy,
      );

    final guide = Paint()
      ..color = const Color(0x8C7899D1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * scale;
    _drawDashedPath(canvas, path, guide, 4 * scale, 8 * scale);

    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = (active ? 9 : 5) * scale
      ..strokeCap = StrokeCap.round
      ..color = active
          ? const Color(0x6638D99C)
          : const Color(0x2255B8F6)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 5 * scale);
    canvas.drawPath(path, glow);

    final routeLine = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 * scale
      ..strokeCap = StrokeCap.round;
    if (active) {
      routeLine.shader = const LinearGradient(
        colors: [Color(0xFF55BAFF), Color(0xFF8DE2FF), Color(0xFF38D99C)],
      ).createShader(Rect.fromLTWH(origin.dx, origin.dy, 660 * scale, 170 * scale));
    } else {
      routeLine.color = const Color(0xFF75B9EC).withOpacity(.20);
    }
    canvas.drawPath(path, routeLine);

    // Device, encrypted gateway and public-internet nodes from the reference.
    final device = point(72, 82);
    final gateway = point(328, 82);
    final internet = point(584, 82);
    canvas.drawCircle(device, 31 * scale, Paint()..color = const Color(0xFF1D3973));
    canvas.drawCircle(
      device,
      31 * scale,
      Paint()
        ..color = const Color(0xFF70CAFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 * scale,
    );
    canvas.drawCircle(gateway, 39 * scale, Paint()..color = const Color(0xFF173D78));
    canvas.drawCircle(
      gateway,
      39 * scale,
      Paint()
        ..color = const Color(0xFF80DDFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 * scale,
    );
    canvas.drawCircle(gateway, 29 * scale, Paint()..color = const Color(0xFF1C5791));
    canvas.drawCircle(internet, 31 * scale, Paint()..color = const Color(0xFF1C4A69));
    canvas.drawCircle(
      internet,
      31 * scale,
      Paint()
        ..color = const Color(0xFF52DBA2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 * scale,
    );
    _drawGlyph(canvas, '▣', device, 20 * scale, const Color(0xFFD9F3FF));
    _drawGlyph(canvas, '⌑', gateway, 22 * scale, Colors.white);
    _drawGlyph(canvas, '◎', internet, 21 * scale, const Color(0xFFD9FFED));

    final connector = Paint()
      ..color = const Color(0xB381A4D5)
      ..strokeWidth = 1 * scale;
    for (final x in [72.0, 328.0, 584.0]) {
      final start = point(x, 119);
      final finish = point(x, 139);
      final vertical = Path()
        ..moveTo(start.dx, start.dy)
        ..lineTo(finish.dx, finish.dy);
      _drawDashedPath(canvas, vertical, connector, 2 * scale, 4 * scale);
    }

    // The HTML preview continuously moves its packet, including while the
    // route is disconnected. Only the route line dims in that state.
    final metric = path.computeMetrics().first;
    final tangent = metric.getTangentForOffset(
      (metric.length * progress.clamp(0.0, 1.0)).toDouble(),
    );
    if (tangent != null) {
      canvas.drawCircle(
        tangent.position,
        10 * scale,
        Paint()
          ..color = const Color(0x6655DDAA)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 5 * scale),
      );
      canvas.drawCircle(
        tangent.position,
        5 * scale,
        Paint()
          ..color = Colors.white
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2 * scale),
      );
    }
  }

  void _drawDashedPath(
    Canvas canvas,
    Path path,
    Paint paint,
    double dashLength,
    double gapLength,
  ) {
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + dashLength, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dashLength + gapLength;
      }
    }
  }

  void _drawGlyph(
    Canvas canvas,
    String glyph,
    Offset center,
    double fontSize,
    Color color,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: glyph,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _RoutePathPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.active != active;
}

class _HeroBackdropPainter extends CustomPainter {
  const _HeroBackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0x1AADD5FF)
      ..strokeWidth = .55;
    for (double x = size.width * .16; x < size.width; x += 34) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += 34) {
      canvas.drawLine(Offset(size.width * .13, y), Offset(size.width, y), gridPaint);
    }
    final ringPaint = Paint()
      ..color = const Color(0x228BD8FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final center = Offset(size.width * .88, size.height * .08);
    for (final radius in [80.0, 112.0, 150.0, 196.0]) {
      canvas.drawCircle(center, radius, ringPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _HeroBackdropPainter oldDelegate) => false;
}

class _TrafficFlowPainter extends CustomPainter {
  const _TrafficFlowPainter({
    required this.samples,
    required this.gatewayMode,
  });

  final List<_TrafficSample> samples;
  final bool gatewayMode;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = const Color(0xFFEAF0F7)
      ..strokeWidth = 1;
    for (var i = 0; i < 4; i++) {
      final y = size.height * (i + .5) / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final visible = samples
        .where((sample) => gatewayMode
            ? sample.gatewayMbps != null
            : sample.receiveMbps != null && sample.sendMbps != null)
        .toList();
    if (visible.isEmpty) return;

    final values = <double>[];
    for (final sample in visible) {
      if (gatewayMode) {
        values.add(sample.gatewayMbps!);
      } else {
        values.add(sample.receiveMbps!);
        values.add(sample.sendMbps!);
      }
    }
    final maxValue = values.fold<double>(.1, (current, value) =>
        math.max(current, value.isFinite && value >= 0 ? value : 0));
    final baseline = size.height * .88;
    final lineHeight = size.height * .78;

    List<Offset> pointsFor(double? Function(_TrafficSample) read) {
      final points = <Offset>[];
      for (var i = 0; i < visible.length; i++) {
        final value = read(visible[i]);
        if (value == null || !value.isFinite || value < 0) continue;
        final x = visible.length == 1
            ? size.width * .96
            : size.width * i / (visible.length - 1);
        final y = baseline - (value / maxValue) * lineHeight;
        points.add(Offset(x, y));
      }
      return points;
    }

    void drawSeries(
      List<Offset> points,
      Color color, {
      bool dashed = false,
      bool fill = false,
    }) {
      if (points.isEmpty) return;
      if (points.length == 1) {
        canvas.drawCircle(points.single, 3.5, Paint()..color = color);
        return;
      }
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final point in points.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      if (fill) {
        final area = Path.from(path)
          ..lineTo(points.last.dx, baseline)
          ..lineTo(points.first.dx, baseline)
          ..close();
        final areaPaint = Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withOpacity(.22), color.withOpacity(0)],
          ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
        canvas.drawPath(area, areaPaint);
      }
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = dashed ? 2 : 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      if (!dashed) {
        canvas.drawPath(path, paint);
      } else {
        for (final metric in path.computeMetrics()) {
          var distance = 0.0;
          while (distance < metric.length) {
            final segmentEnd = math.min(distance + 9, metric.length);
            canvas.drawPath(metric.extractPath(distance, segmentEnd), paint);
            distance += 15;
          }
        }
      }
    }

    if (gatewayMode) {
      drawSeries(
        pointsFor((sample) => sample.gatewayMbps),
        const Color(0xFF2789EE),
        fill: true,
      );
    } else {
      drawSeries(
        pointsFor((sample) => sample.receiveMbps),
        const Color(0xFF2789EE),
        fill: true,
      );
      drawSeries(
        pointsFor((sample) => sample.sendMbps),
        const Color(0xFF8ECDF6),
        dashed: true,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TrafficFlowPainter oldDelegate) =>
      gatewayMode != oldDelegate.gatewayMode ||
      !listEquals(oldDelegate.samples, samples);
}

class _ChartLegend extends StatelessWidget {
  const _ChartLegend({required this.color, required this.label});
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const Gap(5),
          DgText(label, style: const TextStyle(color: _WebDashboardStateColors.muted, fontSize: 9)),
        ],
      );
}

class _ChartTimeLabel extends StatelessWidget {
  const _ChartTimeLabel(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => DgText(label, style: const TextStyle(color: _WebDashboardStateColors.chartLabel, fontSize: 8));
}

class _TrafficFoot extends StatelessWidget {
  const _TrafficFoot({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => RichText(
        text: TextSpan(
          style: const TextStyle(color: _WebDashboardStateColors.muted, fontSize: 9),
          children: [
            TextSpan(text: '${DgUiText.translate(context, label)} '),
            TextSpan(text: value, style: const TextStyle(color: _WebDashboardStateColors.navy, fontWeight: FontWeight.w700)),
          ],
        ),
      );
}

abstract final class _WebDashboardStateColors {
  static const navy = Color(0xFF202F68);
  static const muted = Color(0xFF8493B1);
  static const chartLabel = Color(0xFF9AA7BE);
}

class _BrowserVpnDialog extends StatelessWidget {
  const _BrowserVpnDialog();
  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 450),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.devices_rounded, color: Color(0xFF087CF0), size: 28),
                const Gap(14),
                const DgText('Connect from a supported device', style: TextStyle(color: Color(0xFF202F68), fontSize: 17, fontWeight: FontWeight.w800)),
                const Gap(8),
                const DgText(
                  'A browser can manage your DēGlitch account and view connection information, but it cannot directly start or stop your device VPN. Open the DēGlitch Windows desktop or mobile app to connect or disconnect.',
                  style: TextStyle(color: Color(0xFF7889A8), fontSize: 11, height: 1.55),
                ),
                const Gap(18),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF087CF0)),
                    child: const DgText('Got it'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class _WebModalBackdrop extends StatelessWidget {
  const _WebModalBackdrop({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
            child: const ColoredBox(color: Color(0x12071530)),
          ),
          Center(child: child),
        ],
      );
}

class _WebConnectionProfilePickerDialog extends StatelessWidget {
  const _WebConnectionProfilePickerDialog({
    required this.profiles,
    required this.selectedProfileId,
    required this.activeProfileId,
    required this.canConnect,
  });

  final List<DeGlitchServer> profiles;
  final String selectedProfileId;
  final String? activeProfileId;
  final bool canConnect;

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500, maxHeight: 650),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: DgText(
                        'Choose a connection profile',
                        style: TextStyle(color: Color(0xFF202F68), fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, color: Color(0xFF7082A4)),
                    ),
                  ],
                ),
                const Gap(4),
                const DgText(
                  'Choose a saved DēGlitch connection profile for this device.',
                  style: TextStyle(color: Color(0xFF8090AA), fontSize: 11, height: 1.5),
                ),
                const Gap(15),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: profiles.length,
                    separatorBuilder: (_, __) => const Gap(8),
                    itemBuilder: (context, index) {
                      final profile = profiles[index];
                      final selected = profile.id == selectedProfileId;
                      final active = profile.id == activeProfileId;
                      return Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: selected ? const Color(0xFFF1F8FF) : Colors.white,
                          border: Border.all(
                            color: selected ? const Color(0xFF95CAFF) : const Color(0xFFE1E9F3),
                          ),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(color: const Color(0xFFE8F3FF), borderRadius: BorderRadius.circular(10)),
                              alignment: Alignment.center,
                              child: Text(profile.flag, style: const TextStyle(fontSize: 18)),
                            ),
                            const Gap(10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  DgText(
                                    profile.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Color(0xFF202F68), fontSize: 11, fontWeight: FontWeight.w800),
                                  ),
                                  const Gap(3),
                                  DgText(
                                    '${profile.country} · ${profile.description}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Color(0xFF8C9AB3), fontSize: 9),
                                  ),
                                ],
                              ),
                            ),
                            const Gap(8),
                            DgText(
                              active ? 'ACTIVE' : selected ? 'SELECTED' : 'PROFILE ${index + 1}',
                              style: TextStyle(
                                color: active ? const Color(0xFF168D62) : selected ? const Color(0xFF087CF0) : const Color(0xFF91A0B9),
                                fontSize: 8,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const Gap(8),
                            FilledButton(
                              onPressed: selected ? null : () => Navigator.of(context).pop(profile),
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF087CF0),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                                minimumSize: Size.zero,
                              ),
                              child: DgText(selected ? 'Selected' : 'Select', style: const TextStyle(fontSize: 9)),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const Gap(14),
                Row(
                  children: [
                    Expanded(
                      child: DgText(
                        canConnect
                            ? 'Connect and Disconnect use the selected local profile through the native tunnel service.'
                            : 'Chrome can view your profiles, but browser-only sessions cannot directly start or stop the Windows device connection.',
                        style: const TextStyle(color: Color(0xFF8C9AB3), fontSize: 9, height: 1.4),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const DgText('Close'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
}

class _LocalRouteRecommendation extends StatelessWidget {
  const _LocalRouteRecommendation({
    required this.profile,
    required this.validated,
    required this.diagnostics,
  });

  final DeGlitchServer profile;
  final bool validated;
  final ActivityAwareDiagnosticsResult? diagnostics;

  @override
  Widget build(BuildContext context) {
    final result = diagnostics;
    final latency = result?.udpRttMedianMs;
    final loss = result?.udpProbeLossPct;
    final variation = result?.udpRttVariationMs;
    final checkedAt = result?.completedAtUtc.toLocal();
    String metric(double? value, String suffix) => value == null
        ? 'Not measured'
        : '${value.toStringAsFixed(1)} $suffix';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F8FF),
        border: Border.all(color: const Color(0xFFDCEBFA)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFE3F1FF),
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: const Icon(Icons.public_rounded, color: Color(0xFF087CF0)),
              ),
              const Gap(10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DgText(
                      profile.country,
                      style: const TextStyle(
                        color: Color(0xFF202F68),
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    DgText(
                      validated
                          ? 'Recommended to keep your current connection'
                          : 'Your active connection',
                      style: const TextStyle(color: Color(0xFF7889A8), fontSize: 10),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: validated
                      ? const Color(0xFFE5F7EF)
                      : const Color(0xFFEAF4FF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: DgText(
                  validated ? 'RECOMMENDED' : 'ACTIVE ROUTE',
                  style: TextStyle(
                    color: validated
                        ? const Color(0xFF16895A)
                        : const Color(0xFF087CF0),
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .4,
                  ),
                ),
              ),
            ],
          ),
          const Gap(12),
          DgText(
            validated
                ? 'Recent device-path checks passed on this active DēGlitch connection. Keeping this route is the safest recommendation until fresh, comparable gateway measurements are available.'
                : 'This is the profile currently confirmed active on your device. Run diagnostics to assess the current network path.',
            style: const TextStyle(
              color: Color(0xFF647A9F),
              fontSize: 10,
              height: 1.5,
            ),
          ),
          if (validated && result != null) ...[
            const Gap(12),
            Wrap(
              spacing: 14,
              runSpacing: 7,
              children: [
                _RouteEvidence(label: 'Device-path RTT', value: metric(latency, 'ms')),
                _RouteEvidence(label: 'Probe request loss', value: metric(loss, '%')),
                _RouteEvidence(label: 'RTT variation', value: metric(variation, 'ms')),
              ],
            ),
            if (checkedAt != null) ...[
              const Gap(8),
              DgText(
                'Device checks · ${checkedAt.toIso8601String().replaceFirst('T', ' ').substring(0, 19)}',
                style: const TextStyle(color: Color(0xFF91A1BB), fontSize: 9),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _RouteEvidence extends StatelessWidget {
  const _RouteEvidence({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DgText(label, style: const TextStyle(color: Color(0xFF8798B4), fontSize: 8)),
          const Gap(2),
          DgText(value, style: const TextStyle(color: Color(0xFF263B70), fontSize: 10, fontWeight: FontWeight.w800)),
        ],
      );
}

class _WebAssistantQuickDialog extends StatefulWidget {
  const _WebAssistantQuickDialog({required this.onOpenFullAssistant});
  final VoidCallback onOpenFullAssistant;
  @override
  State<_WebAssistantQuickDialog> createState() => _WebAssistantQuickDialogState();
}

class _WebAssistantQuickDialogState extends State<_WebAssistantQuickDialog> {
  final _controller = TextEditingController(text: 'Why is my connection slow?');
  final _responseScrollController = ScrollController();
  bool _busy = false;
  String? _answer;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    _responseScrollController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final message = _controller.text.trim();
    if (message.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _answer = null;
      _error = null;
    });
    try {
      final answer = await AiAssistantService.instance.sendMessage(message);
      if (mounted) setState(() => _answer = answer);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewport = MediaQuery.sizeOf(context);
    final dialogWidth = math.min(620.0, math.max(240.0, viewport.width - 48));
    final dialogHeight = math.min(640.0, math.max(200.0, viewport.height - 56));

    Widget responseBody() {
      if (_answer != null) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: const Color(0xFFEDF7FF),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFDCEBFA)),
          ),
          child: Scrollbar(
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: _responseScrollController,
              primary: false,
              physics: const ClampingScrollPhysics(),
              child: SelectableText(
                DgUiText.assistantAnswer(context, _answer!),
                style: const TextStyle(
                  color: Color(0xFF38547E),
                  fontSize: 11,
                  height: 1.55,
                ),
              ),
            ),
          ),
        );
      }
      if (_error != null) {
        return SingleChildScrollView(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF1F1),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: const Color(0xFFF1D2D4)),
            ),
            child: DgSelectableText(
              _error!,
              style: const TextStyle(
                color: Color(0xFFD9515B),
                fontSize: 10,
                height: 1.45,
              ),
            ),
          ),
        );
      }
      return const Center(
        child: DgText(
          'Ask about your connection, available measurements or DēGlitch settings.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFF91A1BB), fontSize: 11),
        ),
      );
    }

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.all(18),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: dialogWidth,
          maxHeight: dialogHeight,
        ),
        child: SizedBox(
          width: dialogWidth,
          height: dialogHeight,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
            child: Column(
              mainAxisSize: MainAxisSize.max,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF57C9FB), Color(0xFF087CF0)],
                        ),
                        borderRadius: BorderRadius.all(Radius.circular(11)),
                      ),
                      child: const Icon(
                        Icons.auto_awesome_rounded,
                        color: Colors.white,
                        size: 19,
                      ),
                    ),
                    const Gap(11),
                    const Expanded(
                      child: DgText(
                        'DēGlitch Assistant',
                        style: TextStyle(
                          color: Color(0xFF202F68),
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: DgUiText.translate(context, 'Close assistant'),
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const Gap(6),
                const DgText(
                  'Ask about connection quality, gateway choices, diagnostics or settings. The assistant uses your account and available measurements.',
                  style: TextStyle(
                    color: Color(0xFF8090AA),
                    fontSize: 11,
                    height: 1.5,
                  ),
                ),
                const Gap(12),
                TextField(
                  controller: _controller,
                  minLines: 1,
                  maxLines: 3,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                    hintText: DgUiText.translate(context, 'Ask about your connection…'),
                    filled: true,
                    fillColor: const Color(0xFFF7FAFE),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(11),
                      borderSide: const BorderSide(color: Color(0xFFDFE9F5)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(11),
                      borderSide: const BorderSide(color: Color(0xFFDFE9F5)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(11),
                      borderSide: const BorderSide(
                        color: Color(0xFF087CF0),
                        width: 1.3,
                      ),
                    ),
                  ),
                ),
                if (_busy) ...[
                  const Gap(10),
                  const LinearProgressIndicator(
                    minHeight: 2,
                    color: Color(0xFF087CF0),
                    backgroundColor: Color(0xFFEAF4FF),
                  ),
                ],
                const Gap(12),
                Expanded(child: responseBody()),
                const Gap(10),
                Row(
                  children: [
                    TextButton(
                      onPressed: widget.onOpenFullAssistant,
                      child: const DgText(
                        'Open full assistant',
                        style: TextStyle(color: Color(0xFF087CF0), fontWeight: FontWeight.w700),
                      ),
                    ),
                    const Spacer(),
                    FilledButton.icon(
                      onPressed: _busy ? null : _send,
                      icon: const Icon(Icons.send_rounded, size: 15),
                      label: const DgText('Send'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF087CF0),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

}


String _countryFlag(String countryCode) {
  final code = countryCode.trim().toUpperCase();
  if (code.length != 2 || !RegExp(r'^[A-Z]{2}$').hasMatch(code)) {
    return '◎';
  }
  return String.fromCharCodes(
    code.codeUnits.map((unit) => 0x1F1E6 + unit - 0x41),
  );
}

class _WebDashboardSnapshot {
  const _WebDashboardSnapshot({
    required this.catalogue,
    required this.preferences,
    required this.tunnelActive,
    required this.selectedServerId,
    required this.activeServerId,
    required this.receivedBytes,
    required this.sentBytes,
    required this.tunnelStatusError,
    required this.nativeVpnAvailable,
  });

  factory _WebDashboardSnapshot.empty({required bool nativeVpnAvailable}) =>
      _WebDashboardSnapshot(
        catalogue: null,
        preferences: const ConnectivityPreferences(),
        tunnelActive: null,
        selectedServerId: null,
        activeServerId: null,
        receivedBytes: null,
        sentBytes: null,
        tunnelStatusError: null,
        nativeVpnAvailable: nativeVpnAvailable,
        );

  final GatewayCatalogueSnapshot? catalogue;
  final ConnectivityPreferences preferences;
  final bool? tunnelActive;
  final String? selectedServerId;
  final String? activeServerId;
  final int? receivedBytes;
  final int? sentBytes;
  final String? tunnelStatusError;
  final bool nativeVpnAvailable;

  _WebDashboardSnapshot copyWith({
    GatewayCatalogueSnapshot? catalogue,
    bool hasLiveTunnelStatus = false,
    bool? liveTunnelActive,
    int? liveReceivedBytes,
    int? liveSentBytes,
    String? liveActiveServerId,
  }) {
    return _WebDashboardSnapshot(
      catalogue: catalogue ?? this.catalogue,
      preferences: preferences,
      tunnelActive: hasLiveTunnelStatus ? liveTunnelActive : tunnelActive,
      selectedServerId: selectedServerId,
      activeServerId: hasLiveTunnelStatus
          ? (liveTunnelActive == true ? liveActiveServerId : null)
          : activeServerId,
      receivedBytes: hasLiveTunnelStatus ? liveReceivedBytes : receivedBytes,
      sentBytes: hasLiveTunnelStatus ? liveSentBytes : sentBytes,
      tunnelStatusError: tunnelStatusError,
      nativeVpnAvailable: nativeVpnAvailable,
    );
  }
}

class _WebCard extends StatefulWidget {
  const _WebCard({
    required this.child,
    this.background = Colors.white,
    this.borderColor = const Color(0xFFDFE9F5),
  });

  final Widget child;
  final Color background;
  final Color borderColor;

  @override
  State<_WebCard> createState() => _WebCardState();
}

class _WebCardState extends State<_WebCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        width: double.infinity,
        padding: const EdgeInsets.all(17),
        transform: Matrix4.translationValues(0, _hovered ? -1.5 : 0, 0),
        decoration: BoxDecoration(
          color: widget.background,
          border: Border.all(color: widget.borderColor),
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF244B83).withValues(alpha: _hovered ? .085 : .045),
              blurRadius: _hovered ? 30 : 22,
              offset: Offset(0, _hovered ? 10 : 7),
            ),
          ],
        ),
        child: widget.child,
      ),
    );
  }
}

class _WebCardHeading extends StatelessWidget {
  const _WebCardHeading({
    required this.title,
    required this.subtitle,
    required this.tag,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final String tag;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DgText(title, style: const TextStyle(color: Color(0xFF202F68), fontSize: 13, fontWeight: FontWeight.w800)),
              const Gap(4),
              DgText(subtitle, style: const TextStyle(color: Color(0xFF8998B4), fontSize: 10, height: 1.4)),
            ],
          ),
        ),
        const Gap(8),
        if (trailing != null) trailing!,
        _SmallTag(tag),
      ],
    );
  }
}

class _SmallTag extends StatelessWidget {
  const _SmallTag(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F6FC),
        borderRadius: BorderRadius.circular(7),
      ),
      child: DgText(text, style: const TextStyle(color: Color(0xFF7486A8), fontSize: 8, fontWeight: FontWeight.w800, letterSpacing: .3)),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.foot,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final String value;
  final String foot;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFDFE9F5)),
        borderRadius: BorderRadius.circular(13),
        boxShadow: const [
          BoxShadow(
            color: Color(0x09244779),
            blurRadius: 18,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: DgText(label, style: const TextStyle(color: Color(0xFF8493B1), fontSize: 10, fontWeight: FontWeight.w600))),
              Container(
                width: 27,
                height: 27,
                decoration: BoxDecoration(color: accent.withValues(alpha: .09), borderRadius: BorderRadius.circular(8)),
                child: Icon(icon, color: accent, size: 15),
              ),
            ],
          ),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: DgText(value, style: const TextStyle(color: Color(0xFF202F68), fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -.7)),
          ),
          const Gap(4),
          DgText(foot, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF8A99B3), fontSize: 8)),
        ],
      ),
    );
  }
}

class _UnavailablePanel extends StatelessWidget {
  const _UnavailablePanel({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FAFE),
        border: Border.all(color: const Color(0xFFE5EDF7)),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFF91A2BE), size: 19),
          const Gap(10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DgText(title, style: const TextStyle(color: Color(0xFF43577F), fontSize: 10, fontWeight: FontWeight.w800)),
                const Gap(4),
                DgText(message, style: const TextStyle(color: Color(0xFF8797B3), fontSize: 9, height: 1.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TrafficValue extends StatelessWidget {
  const _TrafficValue({
    required this.icon,
    required this.label,
    required this.value,
    required this.tone,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FBFE),
        border: Border.all(color: const Color(0xFFEDF2F8)),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [Icon(icon, color: tone, size: 17), const Gap(7), DgText(label, style: const TextStyle(color: Color(0xFF8493B1), fontSize: 9))]),
          const Gap(8),
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: DgText(value, style: const TextStyle(color: Color(0xFF202F68), fontSize: 18, fontWeight: FontWeight.w800))),
        ],
      ),
    );
  }
}

class _GatewayFeature extends StatelessWidget {
  const _GatewayFeature({
    required this.entry,
    required this.recommended,
    this.deviceValidated = false,
  });
  final GatewayCatalogueEntry entry;
  final bool recommended;
  final bool deviceValidated;

  @override
  Widget build(BuildContext context) {
    final fresh = entry.isHealthFresh();
    final latency = !fresh || entry.latencyMs == null
        ? '—'
        : '${entry.latencyMs!.toStringAsFixed(0)} ms';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFDCEBFA)),
        gradient: const LinearGradient(colors: [Color(0xFFF3F9FF), Colors.white]),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 37,
            height: 37,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFE8F3FF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              _countryFlag(entry.countryCode),
              style: const TextStyle(fontSize: 18),
            ),
          ),
          const Gap(10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DgText(entry.displayName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF202F68), fontSize: 11, fontWeight: FontWeight.w800)),
                const Gap(3),
                DgText(
                  deviceValidated
                      ? 'Active route · recent connection tests passed'
                      : recommended
                          ? 'Best server right now · not currently selected'
                          : fresh
                              ? '${entry.city}, ${entry.country}'
                              : 'Active route · no fresh gateway health values',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Color(0xFF8A99B3), fontSize: 8, height: 1.4),
                ),
              ],
            ),
          ),
          const Gap(8),
          if (deviceValidated)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F8F0),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const DgText(
                'RECOMMENDED',
                style: TextStyle(
                  color: Color(0xFF168D62),
                  fontSize: 7.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .3,
                ),
              ),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                DgText(latency, style: const TextStyle(color: Color(0xFF1C9A6B), fontSize: 12, fontWeight: FontWeight.w800)),
                const Gap(2),
                const DgText('LATENCY', style: TextStyle(color: Color(0xFF91A0B9), fontSize: 7, letterSpacing: .5)),
              ],
            ),
        ],
      ),
    );
  }
}

class _GatewayRow extends StatelessWidget {
  const _GatewayRow({required this.entry});
  final GatewayCatalogueEntry entry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFF0F3F8)))),
      child: Row(
        children: [
          Text(
            _countryFlag(entry.countryCode),
            style: const TextStyle(fontSize: 16),
          ),
          const Gap(9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DgText(entry.displayName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF40547D), fontSize: 10, fontWeight: FontWeight.w700)),
                const Gap(3),
                DgText('${entry.city}, ${entry.country}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF9AA8C0), fontSize: 8)),
              ],
            ),
          ),
          DgText(
            entry.isHealthFresh() && entry.latencyMs != null
                ? '${entry.latencyMs!.toStringAsFixed(0)} ms'
                : '— ms',
            style: TextStyle(
              color: entry.isHealthFresh() ? const Color(0xFF1C9A6B) : const Color(0xFF9AA7BE),
              fontSize: 9,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityChip extends StatelessWidget {
  const _ActivityChip({
    required this.name,
    required this.icon,
    required this.priority,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final IconData icon;
  final String priority;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 170),
        curve: Curves.easeOutCubic,
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFEDF7FF) : const Color(0xFFFBFDFF),
          border: Border.all(color: selected ? const Color(0xFF6BB8F4) : const Color(0xFFE7EEF7)),
          borderRadius: BorderRadius.circular(10),
          boxShadow: selected
              ? const [BoxShadow(color: Color(0x1474B8F3), blurRadius: 10, offset: Offset(0, 3))]
              : const [],
        ),
        child: Column(
          children: [
            Icon(icon, size: 19, color: selected ? const Color(0xFF166EC4) : const Color(0xFF8292AE)),
            const Gap(6),
            DgText(name, textAlign: TextAlign.center, maxLines: 2, style: TextStyle(color: selected ? const Color(0xFF166EC4) : const Color(0xFF8090AE), fontSize: 8, fontWeight: FontWeight.w800)),
            const Gap(3),
            DgText(priority, style: const TextStyle(color: Color(0xFF9AA8C0), fontSize: 7)),
          ],
        ),
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(color: const Color(0xFFF0F6FD), borderRadius: BorderRadius.circular(7)),
          child: Icon(icon, color: const Color(0xFF5D759E), size: 14),
        ),
        const Gap(8),
        Expanded(child: DgText(label, style: const TextStyle(color: Color(0xFF7182A2), fontSize: 9))),
        DgText(value, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w800)),
      ],
    );
  }
}

class _ConnectionEventItem extends StatelessWidget {
  const _ConnectionEventItem({
    required this.time,
    required this.description,
    required this.status,
  });

  final String time;
  final String description;
  final String status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'active' || 'completed' || 'successful' => const Color(0xFF23B87B),
      'interrupted' || 'issue' => const Color(0xFFE9A43A),
      _ => const Color(0xFF9AA8C0),
    };
    return Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const Gap(8),
        Expanded(
          child: RichText(
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            text: TextSpan(
              style: const TextStyle(color: Color(0xFF7484A2), fontSize: 9, height: 1.4),
              children: [
                TextSpan(
                  text: '${DgUiText.translate(context, time)}  ·  ',
                  style: const TextStyle(color: Color(0xFF40547D), fontWeight: FontWeight.w700),
                ),
                TextSpan(text: DgUiText.translate(context, description)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final server = data['serverName'] is String ? data['serverName'] as String : 'DēGlitch server';
    final state = data['status'] is String ? (data['status'] as String).toUpperCase() : 'RECORDED';
    final startValue = data['startedAt'];
    final startedAt = startValue is Timestamp
        ? startValue.toDate()
        : startValue is DateTime
            ? startValue
            : null;
    final date = startedAt == null
        ? DgUiText.translate(context, 'Time not recorded')
        : '${startedAt.toLocal().toString().substring(0, 16)}';
    final received = data['bytesReceived'] is num ? (data['bytesReceived'] as num).toInt() : null;
    final sent = data['bytesSent'] is num ? (data['bytesSent'] as num).toInt() : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 29,
            height: 29,
            decoration: BoxDecoration(color: const Color(0xFFEAF5FF), borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.vpn_lock_rounded, color: Color(0xFF2587D8), size: 16),
          ),
          const Gap(10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DgText(server, style: const TextStyle(color: Color(0xFF40547D), fontSize: 10, fontWeight: FontWeight.w800)),
                const Gap(3),
                DgText('$date · ${received == null ? 'RX —' : 'RX ${_bytes(received)}'} · ${sent == null ? 'TX —' : 'TX ${_bytes(sent)}'}', style: const TextStyle(color: Color(0xFF8A99B3), fontSize: 8)),
              ],
            ),
          ),
          const Gap(8),
          DgText(state, style: TextStyle(color: state == 'ACTIVE' ? const Color(0xFF18A66A) : const Color(0xFF8A99B3), fontSize: 8, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  static String _bytes(int value) {
    if (value < 1024) return '$value B';
    if (value < 1024 * 1024) return '${(value / 1024).toStringAsFixed(1)} KB';
    return '${(value / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
