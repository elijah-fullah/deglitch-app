import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_wireguard/flutter_wireguard.dart' as wg;

import '../model/de_glitch_server.dart';
import '../services/client_gateway_quality_upload_service.dart';
import '../services/dg_ui_text.dart';
import '../services/gateway_catalogue_service.dart';
import '../services/gateway_quality_probe_service.dart';
import '../services/gateway_auto_connect_service.dart';
import '../services/more_preferences_service.dart';
import '../services/wireguard_service.dart';

/// Shared live gateway health and client-to-gateway quality panel.
///
/// Server CPU/memory/peer observations come from the authenticated gateway
/// agent. RTT and UDP probe non-response come from this device's foreground
/// probe window. The two sources and their timestamps remain distinct.
class GatewayQualityPanel extends StatefulWidget {
  const GatewayQualityPanel({
    super.key,
    this.selectedEndpointId,
    this.compact = false,
    this.showRunButton = true,
    this.showAutoConnect = false,
    this.onTap,
  });

  final String? selectedEndpointId;
  final bool compact;
  final bool showRunButton;
  final bool showAutoConnect;
  final VoidCallback? onTap;

  @override
  State<GatewayQualityPanel> createState() => _GatewayQualityPanelState();
}

class _GatewayQualityPanelState extends State<GatewayQualityPanel> {
  late Stream<GatewayCatalogueSnapshot> _catalogueStream;
  final GatewayQualityProbeService _probeService = GatewayQualityProbeService();
  List<GatewayQualityMeasurement> _measurements = const [];
  bool _loadingHistory = true;
  bool _probing = false;
  bool _switching = false;
  String? _error;
  bool _tunnelActive = false;
  bool _tunnelContextKnown = false;
  String? _activeServerId;
  StreamSubscription<wg.TunnelStatus>? _statusSubscription;
  StreamSubscription<MorePreferences>? _preferenceSubscription;
  StreamSubscription<MorePreferences>? _localPreferenceSubscription;
  wg.TunnelStatus? _latestNativeStatus;
  bool _autoConnectEnabled = false;

  bool get _nativeProbeAvailable =>
      !kIsWeb &&
      const {
        TargetPlatform.android,
        TargetPlatform.iOS,
        TargetPlatform.windows,
        TargetPlatform.macOS,
        TargetPlatform.linux,
      }.contains(defaultTargetPlatform);

  @override
  void initState() {
    super.initState();
    _catalogueStream = GatewayCatalogueService().watchPublished();
    unawaited(_refreshTunnelContext());
    unawaited(_loadLatest());
    unawaited(_loadAutoConnectPreference());
    _localPreferenceSubscription = MorePreferencesService.instance.localChanges
        .listen(_applyAutoConnectPreference);
    _preferenceSubscription = MorePreferencesService.instance.watch().listen(
      _applyAutoConnectPreference,
      onError: (Object error, StackTrace stackTrace) {
        debugPrint(
          'Gateway panel Auto-connect preference stream error: $error',
        );
      },
    );
    _statusSubscription = WireGuardService.instance.statusStream.listen((
      status,
    ) {
      if (status.name == WireGuardService.tunnelName) {
        _latestNativeStatus = status;
        unawaited(_refreshTunnelContext());
      }
    });
  }

  @override
  void dispose() {
    _statusSubscription?.cancel();
    _preferenceSubscription?.cancel();
    _localPreferenceSubscription?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant GatewayQualityPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedEndpointId != widget.selectedEndpointId) {
      // The measurement history is device-local and contains all three
      // gateways, so only the displayed filter changes here.
      setState(() {});
    }
  }

  Future<wg.TunnelStatus?> _readNativeTunnelStatus() {
    // tunnelNames()/strict status is available to both native app targets.
    // _refreshTunnelContext still applies the regular status/stream fallback,
    // but an enumeration error never becomes a false disconnected state.
    return WireGuardService.instance.getStatusStrict();
  }

  Future<void> _refreshTunnelContext() async {
    try {
      final wireGuard = WireGuardService.instance;
      await wireGuard.initialize();
      wg.TunnelStatus? status;
      try {
        status = await _readNativeTunnelStatus();
      } catch (_) {
        if (_latestNativeStatus?.state == wg.TunnelState.up) {
          status = _latestNativeStatus;
        } else {
          rethrow;
        }
      }
      if (status == null) {
        status = await wireGuard.getStatus();
      }
      if (status == null && _latestNativeStatus?.state == wg.TunnelState.up) {
        status = _latestNativeStatus;
      }
      final isUp = status?.state == wg.TunnelState.up;
      String? activeId;
      if (isUp) {
        activeId = await wireGuard.getActiveServerId();
      }
      if (!mounted) return;
      setState(() {
        _tunnelContextKnown = true;
        _tunnelActive = isUp;
        _activeServerId =
            isUp &&
                activeId != null &&
                DeGlitchServerCatalogue.containsId(activeId)
            ? activeId
            : null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _tunnelContextKnown = false;
        _tunnelActive = false;
        _activeServerId = null;
      });
      debugPrint('Could not read active gateway for quality panel: $error');
    }
  }

  Future<void> _loadAutoConnectPreference() async {
    try {
      _applyAutoConnectPreference(await MorePreferencesService.instance.load());
    } catch (error) {
      debugPrint(
        'Could not load Auto-connect preference in gateway panel: $error',
      );
    }
  }

  void _applyAutoConnectPreference(MorePreferences value) {
    if (!mounted || _autoConnectEnabled == value.autoConnect) return;
    setState(() => _autoConnectEnabled = value.autoConnect);
  }

  Future<void> _loadLatest() async {
    try {
      final values = await _probeService.loadLatest();
      if (!mounted) return;
      setState(() {
        _measurements = values;
        _loadingHistory = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingHistory = false;
        _error = 'Local measurement history unavailable: $error';
      });
    }
  }

  Future<void> _runProbes() async {
    if (!_nativeProbeAvailable || _probing || _switching) return;
    setState(() {
      _probing = true;
      _error = null;
    });
    try {
      await _refreshTunnelContext();
      if (!_tunnelContextKnown) {
        throw StateError(
          'The active VPN route could not be verified. No gateway was assumed.',
        );
      }
      final tunnelActive = _tunnelActive;
      final activeServerId = _activeServerId;
      final List<GatewayQualityMeasurement> values;
      if (tunnelActive) {
        if (activeServerId == null ||
            !DeGlitchServerCatalogue.containsId(activeServerId)) {
          throw StateError(
            'The active VPN profile could not be identified. No gateway quality result was attributed to a different server.',
          );
        }
        final activeServer = DeGlitchServerCatalogue.byId(activeServerId);
        values = [
          await _probeService
              .probeServer(
                activeServer,
                measuredWhileDglitchTunnelActive: true,
                activeDglitchServerId: activeServerId,
              )
              .timeout(const Duration(seconds: 30)),
        ];
      } else if (widget.selectedEndpointId != null) {
        final selectedServer = DeGlitchServerCatalogue.byEndpointId(
          widget.selectedEndpointId!,
        );
        values = selectedServer == null
            ? const []
            : [
                await _probeService
                    .probeServer(selectedServer)
                    .timeout(const Duration(seconds: 30)),
              ];
      } else {
        values = await _probeService
            .probeAll(measuredWhileDglitchTunnelActive: false)
            .timeout(const Duration(seconds: 45));
      }
      if (!mounted) return;
      setState(() {
        _tunnelContextKnown = true;
        _tunnelActive = tunnelActive;
        _activeServerId = activeServerId;
        _measurements = values;
      }); // Upload only after the user presses Measure and has enabled sharing.
      // Upload errors never invalidate local measurement results or tunnel state.
      try {
        final upload = await ClientGatewayQualityUploadService.instance
            .uploadIfConsented(values);
        if (mounted && upload.uploaded) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: DgText(
                  'Shared ${upload.uploadedCount} client quality observation(s) securely.',
                ),
              ),
            );
        }
      } catch (error) {
        debugPrint('Client quality sharing failed: ${error.runtimeType}');
        if (mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              const SnackBar(
                content: DgText(
                  'Measurements are saved on this device; cloud sharing did not complete.',
                ),
              ),
            );
        }
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Gateway probes could not complete: $error');
    } finally {
      if (mounted) setState(() => _probing = false);
    }
  }

  Future<void> _autoConnect() async {
    if (!_nativeProbeAvailable || _switching || _probing) return;
    setState(() {
      _switching = true;
      _error = null;
    });
    try {
      final outcome = await GatewayAutoConnectService().enable();
      await _refreshTunnelContext();
      await _loadLatest();
      if (!mounted) return;
      setState(() => _autoConnectEnabled = true);

      final message = outcome.wasAlreadyConnected
          ? outcome.server == null
                ? 'Best-server Auto-connect enabled. Your existing DēGlitch tunnel is being kept while fresh independent gateway measurements are collected. The active gateway identity has not yet been verified; DēGlitch will retry its assessment automatically.'
                : 'Best-server Auto-connect enabled. ${outcome.server!.name} is the verified active gateway. DēGlitch will compare independent underlay measurements and switch only when another gateway is consistently better.'
          : outcome.selectedByMeasuredRanking
          ? 'Auto-connect enabled. Connected to ${outcome.server!.name}, the best gateway in the latest fresh independent assessment.'
          : 'Auto-connect enabled. Connected to ${outcome.server!.name} as a recovery fallback because comparable measurements were unavailable. Best-server assessment will retry.';
      final fullMessage = outcome.detail == null
          ? message
          : '$message ${outcome.detail}';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: DgText(fullMessage)));
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Auto-connect could not be enabled: $error');
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: DgText('Auto-connect could not be enabled: $error')),
        );
    } finally {
      if (mounted) setState(() => _switching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<GatewayCatalogueSnapshot>(
      stream: _catalogueStream,
      builder: (context, snapshot) {
        final allEntries = [...?snapshot.data?.endpoints]
          ..sort((a, b) => a.displayName.compareTo(b.displayName));
        final activeServer =
            _tunnelActive &&
                _activeServerId != null &&
                DeGlitchServerCatalogue.containsId(_activeServerId!)
            ? DeGlitchServerCatalogue.byId(_activeServerId!)
            : null;
        final targetEndpointId = _tunnelActive
            ? activeServer?.endpointId
            : widget.selectedEndpointId;
        final entries = !_tunnelContextKnown
            ? const <GatewayCatalogueEntry>[]
            : targetEndpointId == null
            ? (_tunnelActive ? const <GatewayCatalogueEntry>[] : allEntries)
            : allEntries
                  .where((entry) => entry.endpointId == targetEndpointId)
                  .toList();
        final activeServerForMeasurements = activeServer;
        final filteredMeasurements = {
          if (_tunnelContextKnown)
            for (final item in _measurements)
              if ((!_tunnelActive && !item.measuredWhileDglitchTunnelActive) ||
                  (activeServerForMeasurements != null &&
                      item.endpointId ==
                          activeServerForMeasurements.endpointId &&
                      item.measuredWhileDglitchTunnelActive &&
                      item.activeDglitchServerId ==
                          activeServerForMeasurements.id))
                item.endpointId: item,
        };
        final measurements = filteredMeasurements;

        final content = Container(
          width: double.infinity,
          padding: EdgeInsets.all(widget.compact ? 12 : 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFDCE8F6)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x071B3765),
                blurRadius: 16,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.monitor_heart_outlined,
                    color: Color(0xFF087CF0),
                    size: 19,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DgText(
                      widget.selectedEndpointId == null
                          ? 'Gateway health & quality'
                          : 'Gateway health',
                      style: const TextStyle(
                        color: Color(0xFF202F68),
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (widget.showRunButton && _nativeProbeAvailable)
                    TextButton.icon(
                      onPressed: _probing || _switching ? null : _runProbes,
                      icon: _probing
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.radar_rounded, size: 15),
                      label: DgText(_probing ? 'Measuring…' : 'Measure'),
                    ),
                ],
              ),
              const SizedBox(height: 9),
              if (snapshot.hasError)
                const DgText(
                  'Published gateway observations are temporarily unavailable.',
                  style: TextStyle(color: Color(0xFF7A8DA8), fontSize: 11),
                )
              else if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData)
                const LinearProgressIndicator(minHeight: 2)
              else if (entries.isEmpty)
                DgText(
                  !_tunnelContextKnown
                      ? 'Checking the native VPN state. Gateway data will remain hidden until the active route is known.'
                      : _tunnelActive
                      ? 'The active DēGlitch profile could not be identified, so no other gateway is shown as the current connection.'
                      : 'No matching published gateway record was returned.',
                  style: TextStyle(color: Color(0xFF7A8DA8), fontSize: 11),
                )
              else
                for (var index = 0; index < entries.length; index++) ...[
                  if (index > 0) const Divider(height: 16),
                  _buildGatewayRow(
                    entries[index],
                    measurements[entries[index].endpointId],
                  ),
                ],
              if (_loadingHistory && _measurements.isEmpty) ...[
                const SizedBox(height: 8),
                const LinearProgressIndicator(minHeight: 2),
              ],
              if (_error != null) ...[
                const SizedBox(height: 8),
                DgText(
                  _error!,
                  style: const TextStyle(
                    color: Color(0xFFB54748),
                    fontSize: 10,
                  ),
                ),
              ],
              if (widget.showAutoConnect && _nativeProbeAvailable) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _probing || _switching || _autoConnectEnabled
                        ? null
                        : _autoConnect,
                    icon: _switching
                        ? const SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            _autoConnectEnabled
                                ? Icons.check_circle_rounded
                                : Icons.bolt_rounded,
                            size: 17,
                          ),
                    label: DgText(
                      _switching
                          ? 'Enabling auto-connect…'
                          : _autoConnectEnabled
                          ? 'Auto-connect is on'
                          : 'Auto-connect: best available server',
                    ),
                  ),
                ),
              ],
              if (!_nativeProbeAvailable && widget.showRunButton)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: DgText(
                    'Independent client UDP probes require a supported native DēGlitch app. Browser views show server-side health only.',
                    style: TextStyle(color: Color(0xFF7A8DA8), fontSize: 10),
                  ),
                ),
              if (!widget.compact) ...[
                const SizedBox(height: 8),
                const DgText(
                  'Gateway CPU, memory and interface rates are server-agent observations. RTT, P95 and UDP probe non-response are measured by this device. RTT variation is not formal RTP jitter; UDP non-response is not universal IP packet loss.',
                  style: TextStyle(
                    color: Color(0xFF8395AC),
                    fontSize: 9,
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ),
        );

        if (widget.onTap == null) return content;
        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(16),
            child: content,
          ),
        );
      },
    );
  }

  Widget _buildGatewayRow(
    GatewayCatalogueEntry entry,
    GatewayQualityMeasurement? measurement,
  ) {
    final now = DateTime.now().toUtc();
    final agentFresh = entry.isAgentHealthFresh(now: now);
    final isOnline = agentFresh && entry.operationalStatus == 'online';
    final qualityFresh = measurement?.isFresh(now: now) == true;
    final hasProbeWindow = qualityFresh && measurement!.attempts > 0;
    final hasRttSamples = qualityFresh && measurement!.rttSamplesMs.isNotEmpty;
    // No reply at all has no loss figure: the server may be down or blocking.
    final nonResponse = measurement?.probeNonResponsePercent;
    final qualityReady =
        qualityFresh &&
        measurement!.hasEnoughSamples &&
        measurement.medianRttMs != null;
    final statusColor = isOnline
        ? const Color(0xFF159568)
        : entry.operationalStatus == 'offline'
        ? const Color(0xFFCF4D58)
        : const Color(0xFFB37D2C);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: DgText(
                entry.displayName,
                style: const TextStyle(
                  color: Color(0xFF263D67),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(20),
              ),
              child: DgText(
                isOnline
                    ? 'ONLINE'
                    : agentFresh
                    ? entry.operationalStatus.toUpperCase()
                    : 'STALE / UNKNOWN',
                style: TextStyle(
                  color: statusColor,
                  fontSize: 8,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 15,
          runSpacing: 5,
          children: [
            _metric('CPU', agentFresh ? _percent(entry.cpuPercent) : '—'),
            _metric('MEMORY', agentFresh ? _percent(entry.memoryPercent) : '—'),
            _metric(
              'RECENT HANDSHAKES',
              agentFresh ? '${entry.activeTunnelCount ?? '—'}' : '—',
            ),
            _metric('GATEWAY RX', agentFresh ? _mbps(entry.inboundMbps) : '—'),
            _metric('GATEWAY TX', agentFresh ? _mbps(entry.outboundMbps) : '—'),
            _metric(
              'AGENT',
              agentFresh ? (entry.agentVersion ?? 'unknown') : '—',
            ),
            _metric(
              'MEDIAN RTT',
              hasRttSamples
                  ? '${measurement!.medianRttMs!.toStringAsFixed(1)} ms'
                  : '—',
            ),
            _metric(
              'P95 RTT',
              hasRttSamples
                  ? '${measurement!.p95RttMs!.toStringAsFixed(1)} ms'
                  : '—',
            ),
            _metric(
              'UDP NON-RESPONSE',
              hasProbeWindow && nonResponse != null
                  ? '${nonResponse.toStringAsFixed(1)}%'
                  : hasProbeWindow
                  ? 'No reply'
                  : '—',
            ),
            _metric(
              'RTT VARIATION',
              hasRttSamples && measurement!.rttVariationMs != null
                  ? '${measurement!.rttVariationMs!.toStringAsFixed(1)} ms'
                  : '—',
            ),
            _metric(
              'PROBE REPLIES',
              hasProbeWindow
                  ? '${measurement!.responses}/${measurement!.attempts}'
                  : '—',
            ),
          ],
        ),
        const SizedBox(height: 5),
        DgText(
          [
            if (agentFresh && entry.agentObservedAt != null)
              'Agent observed ${entry.agentObservedAt!.toLocal().toIso8601String()}',
            if (!agentFresh && entry.agentObservedAt != null)
              'Last agent report ${entry.agentObservedAt!.toLocal().toIso8601String()}',
            if (hasProbeWindow)
              'Device probe ${measurement!.methodVersion}, ${measurement!.completedAtUtc.toLocal().toIso8601String()}. ${measurement!.routeContextLabel}. ${qualityReady ? 'Enough replies for comparison.' : 'Insufficient replies for server ranking.'}',
            if (!hasProbeWindow)
              'No fresh client-to-gateway probe window is available.',
          ].join(' · '),
          style: const TextStyle(
            color: Color(0xFF8395AC),
            fontSize: 8.5,
            height: 1.35,
          ),
        ),
      ],
    );
  }

  Widget _metric(String label, String value) => SizedBox(
    width: 126,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DgText(
          label,
          style: const TextStyle(
            color: Color(0xFF8999B0),
            fontSize: 7.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        DgText(
          value,
          style: const TextStyle(
            color: Color(0xFF314B72),
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );

  String _percent(double? value) =>
      value == null ? '—' : '${value.toStringAsFixed(1)}%';
  String _mbps(double? value) =>
      value == null ? '—' : '${value.toStringAsFixed(3)} Mbps';
}
