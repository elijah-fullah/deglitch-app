import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:flutter_wireguard/flutter_wireguard.dart' as wg;
import 'package:gap/gap.dart';
import '../../../../model/de_glitch_server.dart';
import '../../../../services/android_network_probe_service.dart';
import '../../../../services/gateway_catalogue_service.dart';
import '../../../../services/gateway_quality_probe_service.dart';
import '../../../../services/dg_ui_text.dart';
import '../../../../services/wireguard_service.dart';

/// Result states for the DēGlitch diagnostic checklist.
enum DiagnosticCheckState {
  pending,
  running,
  passed,
  failed,
  unavailable,
  cancelled,
}

/// Diagnostic checks supported by the screen.
enum DiagnosticCheckType {
  internetConnection,
  dns,
  packetLoss,
  latency,
  jitter,
  serverLoad,
  vpnEndpoint,
}

/// A result returned by a real diagnostic implementation.
class DiagnosticCheckResult {
  const DiagnosticCheckResult({required this.state, this.detail});

  final DiagnosticCheckState state;
  final String? detail;
}

/// A callback may connect the UI to real probes and the WireGuard service.
///
/// The built-in runner uses the Android probe service and the native VPN
/// status API. Unsupported metrics remain explicitly unavailable.
typedef DiagnosticRunner =
    Future<DiagnosticCheckResult> Function(DiagnosticCheckType check);

class EndUserMobileDiagnostics extends StatefulWidget {
  const EndUserMobileDiagnostics({super.key, this.onRunCheck});

  /// Optional runner used by tests or controlled integrations.
  final DiagnosticRunner? onRunCheck;

  @override
  State<EndUserMobileDiagnostics> createState() => _EndUserMobileDiagnosticsState();
}

class _DiagnosticItem {
  const _DiagnosticItem(this.type, this.title);

  final DiagnosticCheckType type;
  final String title;
}

class _EndUserMobileDiagnosticsState extends State<EndUserMobileDiagnostics> {
  static const Color _blue = Color(0xFF0878F9);
  static const Color _deepBlue = Color(0xFF12447F);
  static const Color _mutedBlue = Color(0xFF7193B7);
  static const Color _page = Color(0xFFF2F8FD);
  static const Color _line = Color(0xFFDCEBFA);
  static const Color _green = Color(0xFF14A779);
  static const Color _red = Color(0xFFE05A5A);
  static const Color _amber = Color(0xFFF0A52B);

  static const List<_DiagnosticItem> _items = [
    _DiagnosticItem(
      DiagnosticCheckType.internetConnection,
      'Internet Connection',
    ),
    _DiagnosticItem(DiagnosticCheckType.dns, 'DNS'),
    _DiagnosticItem(DiagnosticCheckType.packetLoss, 'Gateway UDP Probe Loss'),
    _DiagnosticItem(DiagnosticCheckType.latency, 'Gateway RTT'),
    _DiagnosticItem(DiagnosticCheckType.jitter, 'Gateway RTT Variation'),
    _DiagnosticItem(DiagnosticCheckType.serverLoad, 'Server Load'),
    _DiagnosticItem(DiagnosticCheckType.vpnEndpoint, 'VPN Endpoint'),
  ];

  late Map<DiagnosticCheckType, DiagnosticCheckResult> _results;
  bool _isRunning = false;
  bool _cancelRequested = false;
  int _runId = 0;
  Future<AndroidNetworkProbeWindow>? _probeWindow;
  Future<List<GatewayQualityMeasurement>>? _gatewayQualityFuture;
  Future<GatewayCatalogueSnapshot>? _gatewayCatalogueFuture;
  String? _activeServerId;
  bool _tunnelActive = false;
  bool _connectionStatusKnown = false;
  wg.TunnelStatus? _latestNativeStatus;
  StreamSubscription<wg.TunnelStatus>? _statusSubscription;

  int get _completedCount => _results.values
      .where(
        (result) =>
            result.state == DiagnosticCheckState.passed ||
            result.state == DiagnosticCheckState.failed ||
            result.state == DiagnosticCheckState.unavailable,
      )
      .length;

  @override
  void initState() {
    super.initState();
    _resetResults();
    _statusSubscription = WireGuardService.instance.statusStream.listen(
      (status) {
        if (status.name != WireGuardService.tunnelName) return;
        _latestNativeStatus = status;
        final isUp = status.state == wg.TunnelState.up;
        // Selected and active profiles are different concepts. Never label
        // diagnostics with the selected card when native status only proves
        // that the shared DēGlitch tunnel is UP.
        final activeId = isUp
            ? WireGuardService.instance.activeServerIdNotifier.value
            : null;
        _tunnelActive = isUp;
        _activeServerId = activeId != null &&
                DeGlitchServerCatalogue.containsId(activeId)
            ? activeId
            : null;
        _connectionStatusKnown = true;
        if (mounted) setState(() {});
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Diagnostics VPN status stream error: $error');
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _runDiagnostics();
    });
  }

  void _resetResults() {
    _results = {
      for (final item in _items)
        item.type: const DiagnosticCheckResult(
          state: DiagnosticCheckState.pending,
        ),
    };
  }

  Future<void> _runDiagnostics() async {
    if (_isRunning) return;
    final currentRunId = ++_runId;
    setState(() {
      _isRunning = true;
      _cancelRequested = false;
      _resetResults();
      _probeWindow = null;
      _gatewayQualityFuture = null;
      _gatewayCatalogueFuture = null;
    });

    // Resolve the native tunnel before any gateway probe starts. If the
    // platform cannot establish whether a DēGlitch tunnel is active, do not
    // probe every gateway and accidentally attribute another route to one.
    await _refreshTunnelContext();
    if (!_canContinue(currentRunId)) return;

    for (var index = 0; index < _items.length; index++) {
      if (!_canContinue(currentRunId)) break;
      final item = _items[index];
      setState(() {
        _results[item.type] = const DiagnosticCheckResult(
          state: DiagnosticCheckState.running,
        );
      });

      try {
        final result = await _runOne(item.type);
        if (!_canContinue(currentRunId)) break;
        setState(() => _results[item.type] = result);
      } catch (error) {
        if (!_canContinue(currentRunId)) break;
        setState(() {
          _results[item.type] = DiagnosticCheckResult(
            state: DiagnosticCheckState.failed,
            detail: 'Check failed: $error',
          );
        });
      }
    }

    if (!mounted || currentRunId != _runId) return;
    setState(() {
      if (_cancelRequested) {
        for (final item in _items) {
          if (_results[item.type]!.state == DiagnosticCheckState.pending ||
              _results[item.type]!.state == DiagnosticCheckState.running) {
            _results[item.type] = const DiagnosticCheckResult(
              state: DiagnosticCheckState.cancelled,
            );
          }
        }
      }
      _isRunning = false;
    });
  }

  bool _canContinue(int runId) =>
      mounted && runId == _runId && !_cancelRequested;

  Future<DiagnosticCheckResult> _runOne(DiagnosticCheckType type) async {
    final runner = widget.onRunCheck;
    if (runner != null) return runner(type);

    switch (type) {
      case DiagnosticCheckType.internetConnection:
      case DiagnosticCheckType.dns:
        _probeWindow ??= AndroidNetworkProbeService().collectWindow();
        final window = await _probeWindow!;
        if (type == DiagnosticCheckType.internetConnection) {
          final ok = window.tcpConnected || window.httpsStatusCode == 204;
          return DiagnosticCheckResult(
            state: ok
                ? DiagnosticCheckState.passed
                : DiagnosticCheckState.failed,
            detail: ok
                ? 'Internet reachability verified by TCP/HTTPS probes.'
                : 'Both the TCP and HTTPS reachability probes failed.',
          );
        }
        final dnsOk = window.dnsQueriesSucceeded > 0;
        final mean = window.features.dnsRttMeanMs;
        return DiagnosticCheckResult(
          state: dnsOk
              ? DiagnosticCheckState.passed
              : DiagnosticCheckState.failed,
          detail:
              '${window.dnsQueriesSucceeded}/${window.dnsQueriesSent} DNS queries succeeded'
              '${mean == null ? '' : ' · mean ${mean.toStringAsFixed(1)} ms'}',
        );

      case DiagnosticCheckType.latency:
        final measurements = await _loadGatewayQuality();
        final measured = measurements.where((item) => item.attempts > 0).toList();
        if (measured.isEmpty) {
          return const DiagnosticCheckResult(
            state: DiagnosticCheckState.unavailable,
            detail: 'No gateway UDP probe window was collected.',
          );
        }
        final enough = measured.any((item) => item.hasEnoughSamples);
        return DiagnosticCheckResult(
          state: enough ? DiagnosticCheckState.passed : DiagnosticCheckState.failed,
          detail: measured.map((item) =>
            '${item.serverName}: ${item.medianRttMs == null ? 'RTT unavailable' : 'median ${item.medianRttMs!.toStringAsFixed(1)} ms, P95 ${item.p95RttMs!.toStringAsFixed(1)} ms'}; ${item.responses}/${item.attempts} replies; ${item.hasEnoughSamples ? 'sample threshold met' : 'insufficient samples'}; ${_measurementProvenance(item)}'
          ).join(' · '),
        );

      case DiagnosticCheckType.packetLoss:
        final measurements = await _loadGatewayQuality();
        final measured = measurements.where((item) => item.attempts > 0).toList();
        if (measured.isEmpty) {
          return const DiagnosticCheckResult(
            state: DiagnosticCheckState.unavailable,
            detail: 'No gateway UDP probe window was collected. This is not an ICMP packet-loss test.',
          );
        }
        final enough = measured.any((item) => item.hasEnoughSamples);
        return DiagnosticCheckResult(
          state: enough ? DiagnosticCheckState.passed : DiagnosticCheckState.failed,
          detail: measured.map((item) =>
            '${item.serverName}: ${(item.probeNonResponsePercent ?? 100).toStringAsFixed(1)}% UDP probe non-response (${item.responses}/${item.attempts} replies); ${item.hasEnoughSamples ? 'sample threshold met' : 'insufficient samples'}; this is not universal IP packet loss; ${_measurementProvenance(item)}'
          ).join(' · '),
        );

      case DiagnosticCheckType.jitter:
        final measurements = await _loadGatewayQuality();
        final measured = measurements.where((item) => item.rttVariationMs != null && item.responses >= 2).toList();
        if (measured.isEmpty) {
          return const DiagnosticCheckResult(
            state: DiagnosticCheckState.unavailable,
            detail: 'Gateway RTT variation needs at least two successful UDP echo samples.',
          );
        }
        return DiagnosticCheckResult(
          state: DiagnosticCheckState.passed,
          detail: measured.map((item) =>
            '${item.serverName}: ${item.rttVariationMs!.toStringAsFixed(1)} ms mean absolute successive RTT delta; ${_measurementProvenance(item)}'
          ).join(' · ') + '. This is not RTP inter-arrival jitter.',
        );

      case DiagnosticCheckType.serverLoad:
        final catalogue = await _loadGatewayCatalogue();
        final now = DateTime.now().toUtc();
        if (!_connectionStatusKnown) {
          return const DiagnosticCheckResult(
            state: DiagnosticCheckState.unavailable,
            detail: 'The active VPN route could not be verified. Server load is not attributed to an assumed gateway.',
          );
        }
        if (_tunnelActive && _activeServerId == null) {
          return const DiagnosticCheckResult(
            state: DiagnosticCheckState.unavailable,
            detail: 'The VPN is active, but its current DēGlitch profile could not be identified. Gateway load is not attributed to another location.',
          );
        }
        final activeEndpointId = _tunnelActive
            ? DeGlitchServerCatalogue.byId(_activeServerId!).endpointId
            : null;
        final fresh = catalogue.endpoints.where((entry) =>
          entry.operationalStatus == 'online' &&
          entry.isAgentHealthFresh(now: now) &&
          (activeEndpointId == null || entry.endpointId == activeEndpointId)
        ).toList();
        if (fresh.isEmpty) {
          return const DiagnosticCheckResult(
            state: DiagnosticCheckState.unavailable,
            detail: 'No fresh online gateway-agent resource observations are available.',
          );
        }
        return DiagnosticCheckResult(
          state: DiagnosticCheckState.passed,
          detail: fresh.map((entry) =>
            '${entry.displayName}: CPU ${entry.cpuPercent?.toStringAsFixed(1) ?? 'unavailable'}%, memory ${entry.memoryPercent?.toStringAsFixed(1) ?? 'unavailable'}%, active tunnels ${entry.activeTunnelCount ?? 'unavailable'}, agent ${entry.agentVersion ?? 'unknown'}, observed ${entry.agentObservedAt?.toIso8601String() ?? 'timestamp unavailable'}'
          ).join(' · '),
        );

      case DiagnosticCheckType.vpnEndpoint:
        await _refreshTunnelContext();
        if (!_connectionStatusKnown) {
          return const DiagnosticCheckResult(
            state: DiagnosticCheckState.unavailable,
            detail: 'The native VPN status could not be verified. Gateway measurements are not attributed while tunnel state is unknown.',
          );
        }
        if (!_tunnelActive) {
          return const DiagnosticCheckResult(
            state: DiagnosticCheckState.failed,
            detail: 'No active DēGlitch VPN tunnel was detected.',
          );
        }
        final activeId = _activeServerId;
        if (activeId == null) {
          return const DiagnosticCheckResult(
            state: DiagnosticCheckState.unavailable,
            detail: 'The VPN is active, but the connected gateway profile could not be identified.',
          );
        }
        return DiagnosticCheckResult(
          state: DiagnosticCheckState.passed,
          detail: 'VPN tunnel is up. Connected gateway: ${DeGlitchServerCatalogue.byId(activeId).name}.',
        );
    }
  }

  String _measurementProvenance(GatewayQualityMeasurement measurement) {
    final duration = measurement.completedAtUtc
        .difference(measurement.startedAtUtc)
        .inMilliseconds;
    return 'target ${measurement.targetHost}:${measurement.targetPort}; '
        '${duration}ms window; ${measurement.methodVersion}; '
        '${measurement.routeContextLabel}; '
        'completed ${measurement.completedAtUtc.toIso8601String()}';
  }

  Future<void> _refreshTunnelContext() async {
    final wireGuard = WireGuardService.instance;
    try {
      await wireGuard.initialize();
      wg.TunnelStatus? status;
      try {
        status = await wireGuard.getStatusStrict();
      } catch (error) {
        // A recent native UP event or regular plugin status is still useful
        // when a strict tunnel enumeration transiently fails. Otherwise leave
        // context unknown and suppress gateway-wide comparisons.
        final streamStatus = _latestNativeStatus;
        if (streamStatus?.state == wg.TunnelState.up) {
          status = streamStatus;
        } else {
          final fallbackStatus = await wireGuard.getStatus();
          if (fallbackStatus?.state == wg.TunnelState.up) {
            status = fallbackStatus;
          } else {
            rethrow;
          }
        }
      }

      if (status == null) {
        status = await wireGuard.getStatus();
      }

      final streamStatus = _latestNativeStatus;
      if (status == null && streamStatus?.state == wg.TunnelState.up) {
        status = streamStatus;
      }
      final isUp = status?.state == wg.TunnelState.up;
      String? profileId;
      if (isUp) {
        profileId = await wireGuard.getActiveServerId();
      }

      _tunnelActive = isUp;
      _activeServerId = isUp &&
              profileId != null &&
              DeGlitchServerCatalogue.containsId(profileId)
          ? profileId
          : null;
      _connectionStatusKnown = true;
    } catch (error) {
      _connectionStatusKnown = false;
      _tunnelActive = false;
      _activeServerId = null;
      debugPrint('Diagnostics could not determine active VPN route: $error');
    }
  }

  Future<List<GatewayQualityMeasurement>> _loadGatewayQuality() {
    return _gatewayQualityFuture ??= () async {
      if (!_connectionStatusKnown) {
        return const <GatewayQualityMeasurement>[];
      }

      final probes = GatewayQualityProbeService();
      if (_tunnelActive) {
        final activeServerId = _activeServerId;
        if (activeServerId == null ||
            !DeGlitchServerCatalogue.containsId(activeServerId)) {
          return const <GatewayQualityMeasurement>[];
        }
        final activeServer = DeGlitchServerCatalogue.byId(activeServerId);
        return <GatewayQualityMeasurement>[
          await probes.probeServer(
            activeServer,
            measuredWhileDglitchTunnelActive: true,
            activeDglitchServerId: activeServerId,
            independentUnderlay: false,
          ),
        ];
      }

      return probes.probeAll(
        measuredWhileDglitchTunnelActive: false,
        independentUnderlay: true,
      );
    }();
  }

  Future<GatewayCatalogueSnapshot> _loadGatewayCatalogue() {
    return _gatewayCatalogueFuture ??= GatewayCatalogueService().loadPublished();
  }


  void _cancel() {
    if (!_isRunning) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() => _cancelRequested = true);
  }

  String get _headline {
    if (_isRunning) return 'Running Tests...';
    if (_cancelRequested) return 'Tests Cancelled';
    return 'Diagnostics Complete';
  }

  String _subheadline(BuildContext context) {
    if (_isRunning) return 'This may take a few seconds';
    if (_cancelRequested) return 'You can run the diagnostics again';
    return DgUiText.diagnosticsProgress(
      context,
      _completedCount,
      _items.length,
    );
  }

  @override
  void dispose() {
    _runId++;
    _cancelRequested = true;
    _statusSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;

    return Scaffold(
      backgroundColor: _page,
      appBar: AppBar(
        backgroundColor: _page,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        /*leading: IconButton(
          tooltip: DgUiText.translate(context, 'Back'),
          onPressed: _isRunning ? _cancel : () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          color: _deepBlue,
        ),*/
        title: const DgText(
          'Diagnostics',
          style: TextStyle(
            color: _deepBlue,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  _buildProgressCard(),
                  const Gap(10),
                  _buildConnectionContextCard(),
                  const Gap(14),
                  _buildChecksCard(),
                  const Gap(12),
                  _buildEndpointCard(),
                  if (screenHeight < 660) const Gap(8),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: _isRunning
                      ? _cancel
                      : (_cancelRequested || _completedCount > 0
                            ? _runDiagnostics
                            : () => Navigator.of(context).maybePop()),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _blue,
                    backgroundColor: Colors.white.withValues(alpha: 0.35),
                    side: const BorderSide(
                      color: Color(0xFFCAE5FF),
                      width: 1.5,
                    ),
                    shape: const StadiumBorder(),
                  ),
                  child: DgText(
                    _isRunning
                        ? 'Cancel'
                        : (_cancelRequested || _completedCount > 0
                              ? 'Run Again'
                              : 'Close'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConnectionContextCard() {
    final String title;
    final String detail;
    final IconData icon;
    if (!_connectionStatusKnown) {
      title = 'VPN status unavailable';
      detail = 'Gateway quality results are withheld until the active route can be verified.';
      icon = Icons.warning_amber_rounded;
    } else if (_tunnelActive && _activeServerId != null) {
      final server = DeGlitchServerCatalogue.byId(_activeServerId!);
      title = 'Connected through ${server.name}';
      detail = 'Gateway RTT, UDP probe response and server load below refer to ${server.name} only. Alternative locations are not ranked through this active tunnel.';
      icon = Icons.vpn_lock_rounded;
    } else if (_tunnelActive) {
      title = 'Connected gateway not identified';
      detail = 'No location-specific quality results will be shown until the active profile is identified.';
      icon = Icons.warning_amber_rounded;
    } else {
      title = 'No active DēGlitch tunnel';
      detail = 'Gateway comparisons use the current network route. If another VPN is active, results describe that route.';
      icon = Icons.network_check_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _blue, size: 19),
          const Gap(9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DgText(title, style: const TextStyle(color: _deepBlue, fontSize: 12, fontWeight: FontWeight.w800)),
                const Gap(3),
                DgText(detail, style: const TextStyle(color: _mutedBlue, fontSize: 10, height: 1.35)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF6FF),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFD9EEFF)),
      ),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.8),
              border: Border.all(color: const Color(0xFFBFE2FF), width: 1.5),
            ),
            child: Center(
              child: _isRunning
                  ? SpinKitChasingDots(
                    color: _blue,
                    size: 30,
                  )
                  : Icon(
                      _cancelRequested
                          ? Icons.pause_circle_outline_rounded
                          : Icons.check_circle_outline_rounded,
                      color: _cancelRequested ? _amber : _blue,
                      size: 27,
                    ),
            ),
          ),
          const Gap(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DgText(
                  _headline,
                  style: const TextStyle(
                    color: _deepBlue,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Gap(4),
                DgText(
                  _subheadline(context),
                  style: const TextStyle(
                    color: _mutedBlue,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Gap(8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(50),
                  child: LinearProgressIndicator(
                    minHeight: 4,
                    value: _isRunning ? null : _completedCount / _items.length,
                    backgroundColor: const Color(0xFFD8ECFC),
                    valueColor: const AlwaysStoppedAnimation<Color>(_blue),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChecksCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.93),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _line),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D3A94E8),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          for (var index = 0; index < 5; index++) ...[
            _buildCheckRow(_items[index]),
            if (index != 4)
              const Padding(
                padding: EdgeInsets.only(left: 42),
                child: Divider(height: 1, color: Color(0xFFEEF5FC)),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildEndpointCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.93),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _line),
      ),
      child: Column(
        children: [
          _buildCheckRow(_items[5]),
          const Padding(
            padding: EdgeInsets.only(left: 42),
            child: Divider(height: 1, color: Color(0xFFEEF5FC)),
          ),
          _buildCheckRow(_items[6]),
        ],
      ),
    );
  }

  Widget _buildCheckRow(_DiagnosticItem item) {
    final result = _results[item.type]!;
    final state = result.state;
    final statusLabel = switch (state) {
      DiagnosticCheckState.pending => 'Pending',
      DiagnosticCheckState.running => 'Checking…',
      DiagnosticCheckState.passed => 'Passed',
      DiagnosticCheckState.failed => 'Failed',
      DiagnosticCheckState.unavailable => 'Unavailable',
      DiagnosticCheckState.cancelled => 'Cancelled',
    };
    final color = switch (state) {
      DiagnosticCheckState.passed => _green,
      DiagnosticCheckState.failed => _red,
      DiagnosticCheckState.running => _blue,
      DiagnosticCheckState.unavailable => _mutedBlue,
      DiagnosticCheckState.cancelled => _amber,
      DiagnosticCheckState.pending => _mutedBlue,
    };
    final icon = switch (state) {
      DiagnosticCheckState.passed => Icons.check_rounded,
      DiagnosticCheckState.failed => Icons.close_rounded,
      DiagnosticCheckState.running => Icons.sync_rounded,
      DiagnosticCheckState.unavailable => Icons.remove_rounded,
      DiagnosticCheckState.cancelled => Icons.pause_rounded,
      DiagnosticCheckState.pending => Icons.circle_outlined,
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      child: Row(
        children: [
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: state == DiagnosticCheckState.pending
                  ? Colors.transparent
                  : color,
              border: state == DiagnosticCheckState.pending
                  ? Border.all(color: const Color(0xFF80B5EC), width: 1.7)
                  : null,
            ),
            child: Icon(
              icon,
              size: 13,
              color: state == DiagnosticCheckState.pending
                  ? _mutedBlue
                  : Colors.white,
            ),
          ),
          const Gap(10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DgText(
                  item.title,
                  style: const TextStyle(
                    color: _deepBlue,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (result.detail != null) ...[
                  const Gap(3),
                  DgText(
                    result.detail!,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _mutedBlue, fontSize: 9),
                  ),
                ],
              ],
            ),
          ),
          const Gap(8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(
                alpha: state == DiagnosticCheckState.pending ? 0 : 0.10,
              ),
              borderRadius: BorderRadius.circular(7),
            ),
            child: DgText(
              statusLabel,
              style: TextStyle(
                color: color,
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
