import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_wireguard/flutter_wireguard.dart' as wg;
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../constants/colors/colors.dart';
import '../../../model/de_glitch_server.dart';
import '../../../services/dg_ui_text.dart';
import '../../../services/gateway_catalogue_service.dart';
import '../../../services/server_recommendation_service.dart';
import '../../../services/wireguard_service.dart';
import '../../../widgets/deglitch_brand.dart';
import '../../../widgets/gateway_quality_panel.dart';

/// Desktop/tablet view of the three independent DēGlitch VPN gateways.
///
/// Local profile credentials are supplied by DeGlitchServerCatalogue. Firestore
/// contributes only health/capacity metadata and is joined by the explicit
/// endpointId, gatewayId and clientProfileId mapping for the selected location.
class EndUserWebServers extends StatefulWidget {
  const EndUserWebServers({super.key});

  @override
  State<EndUserWebServers> createState() => _EndUserWebServersState();
}

class _EndUserWebServersState extends State<EndUserWebServers> {
  static const _navy = Color(0xFF202F68);
  static const _blue = Color(0xFF087CF0);
  static const _muted = Color(0xFF7889A8);
  static const _line = Color(0xFFDFE9F5);
  static const _red = Color(0xFFD9515B);

  final WireGuardService _wireGuard = WireGuardService.instance;
  final ServerRecommendationService _recommendations =
      ServerRecommendationService.instance;
  late Stream<GatewayCatalogueSnapshot> _catalogueStream;
  StreamSubscription<wg.TunnelStatus>? _statusSubscription;

  String _query = '';
  String _selectedProfileId = DeGlitchServerCatalogue.defaultServerId;
  String? _activeProfileId;
  String? _busyProfileId;
  String? _statusError;
  bool _tunnelUp = false;
  bool _statusKnown = false;

  List<DeGlitchServer> get _profiles => DeGlitchServerCatalogue.servers;

  bool get _nativeVpnAvailable => !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.windows);

  bool get _strictWindowsStatus =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  @override
  void initState() {
    super.initState();
    _catalogueStream = GatewayCatalogueService().watchPublished();
    _recommendations.current.addListener(_onRecommendationChanged);
    _recommendations.attach();
    _wireGuard.selectedServerIdNotifier.addListener(_syncServiceSelection);
    _wireGuard.activeServerIdNotifier.addListener(_syncServiceSelection);
    if (_nativeVpnAvailable) {
      _statusSubscription = _wireGuard.statusStream.listen(
        _applyTunnelStatus,
        onError: (Object error, StackTrace stackTrace) {
          if (!mounted) return;
          setState(() {
            _statusKnown = false;
            _statusError = error.toString();
          });
        },
      );
    }
    unawaited(_loadLocalState());
  }

  @override
  void dispose() {
    _recommendations.current.removeListener(_onRecommendationChanged);
    _recommendations.detach();
    _wireGuard.selectedServerIdNotifier.removeListener(_syncServiceSelection);
    _wireGuard.activeServerIdNotifier.removeListener(_syncServiceSelection);
    _statusSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadLocalState() async {
    try {
      await _wireGuard.initialize();
      if (!mounted) return;
      setState(() {
        _selectedProfileId = _wireGuard.selectedServerIdNotifier.value;
      });

      // Avoid an unsolicited Windows elevation/UAC request merely by opening
      // this page. The first explicit Connect/Disconnect action checks status.
      if (_nativeVpnAvailable && !_strictWindowsStatus) {
        final status = await _wireGuard.getStatus();
        if (!mounted) return;
        setState(() {
          _statusKnown = true;
          _tunnelUp = status?.state == wg.TunnelState.up;
          _activeProfileId = _tunnelUp
              ? _wireGuard.activeServerIdNotifier.value
              : null;
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _statusError = error.toString());
    }
  }

  void _onRecommendationChanged() {
    if (mounted) setState(() {});
  }

  void _syncServiceSelection() {
    if (!mounted) return;
    final selected = _wireGuard.selectedServerIdNotifier.value;
    final active = _wireGuard.activeServerIdNotifier.value;
    if (_selectedProfileId == selected &&
        (_tunnelUp ? _activeProfileId == active : true)) {
      return;
    }
    setState(() {
      _selectedProfileId = selected;
      if (_tunnelUp) _activeProfileId = active;
    });
  }

  void _applyTunnelStatus(wg.TunnelStatus status) {
    if (!mounted || status.name != WireGuardService.tunnelName) return;
    final up = status.state == wg.TunnelState.up;
    setState(() {
      _statusKnown = true;
      _tunnelUp = up;
      _statusError = null;
      if (!up) {
        _activeProfileId = null;
      } else {
        _activeProfileId = _wireGuard.activeServerIdNotifier.value ??
            _selectedProfileId;
      }
    });
  }

  Future<void> _refreshCatalogue() async {
    setState(() {
      _catalogueStream = GatewayCatalogueService().watchPublished();
    });
  }

  Future<wg.TunnelStatus?> _waitForTunnelState({
    required bool expectedUp,
    Duration timeout = const Duration(seconds: 12),
  }) async {
    final deadline = DateTime.now().add(timeout);
    wg.TunnelStatus? latest;
    do {
      latest = _strictWindowsStatus
          ? await _wireGuard.getStatusStrict()
          : await _wireGuard.getStatus();
      if (expectedUp && latest?.state == wg.TunnelState.up) return latest;
      if (!expectedUp && latest?.state != wg.TunnelState.up) return latest;
      await Future<void>.delayed(const Duration(milliseconds: 400));
    } while (DateTime.now().isBefore(deadline));
    return latest;
  }

  Future<void> _connectProfile(DeGlitchServer profile) async {
    if (!_nativeVpnAvailable || _busyProfileId != null) return;
    setState(() {
      _busyProfileId = profile.id;
      _statusError = null;
    });
    try {
      await _wireGuard.connectToServer(
        profile.id,
        strictStatus: _strictWindowsStatus,
      );
      final status = await _waitForTunnelState(expectedUp: true);
      if (status?.state != wg.TunnelState.up) {
        throw StateError(
          'The DēGlitch connection service did not confirm an active connection. '
          'Check the Windows connection driver, permission request and selected profile.',
        );
      }
      if (!mounted) return;
      setState(() {
        _selectedProfileId = profile.id;
        _activeProfileId = profile.id;
        _tunnelUp = true;
        _statusKnown = true;
      });
      _showMessage('Connected using ${profile.name}.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _statusError = error.toString());
      _showMessage('Could not connect ${profile.name}. Check the DēGlitch desktop connection service and try again.', isError: true);
    } finally {
      if (mounted) setState(() => _busyProfileId = null);
    }
  }

  Future<void> _disconnect() async {
    if (!_nativeVpnAvailable || _busyProfileId != null) return;
    setState(() {
      _busyProfileId = _activeProfileId ?? _selectedProfileId;
      _statusError = null;
    });
    try {
      await _wireGuard.disconnect(strictStatus: _strictWindowsStatus);
      final status = await _waitForTunnelState(expectedUp: false);
      if (status?.state == wg.TunnelState.up) {
        throw StateError('Windows still reports the DēGlitch tunnel as active.');
      }
      if (!mounted) return;
      setState(() {
        _tunnelUp = false;
        _activeProfileId = null;
        _statusKnown = true;
      });
      _showMessage('DēGlitch tunnel disconnected.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _statusError = error.toString());
      _showMessage('Could not disconnect the DēGlitch connection. Check the desktop connection service and try again.', isError: true);
    } finally {
      if (mounted) setState(() => _busyProfileId = null);
    }
  }

  Future<void> _selectProfile(DeGlitchServer profile) async {
    try {
      await _wireGuard.selectServer(profile.id);
      if (!mounted) return;
      setState(() => _selectedProfileId = profile.id);
      _showMessage('${profile.name} selected. Connect when ready.');
    } catch (error) {
      if (!mounted) return;
      _showMessage('Could not select ${profile.name}. Please refresh the server locations and try again.', isError: true);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: DgText(DgUiText.translate(context, message)),
          backgroundColor: isError ? _red : deepBlue,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(18),
        ),
      );
  }

  GatewayCatalogueEntry? _gatewayForProfile(
    GatewayCatalogueSnapshot? snapshot,
    DeGlitchServer profile,
  ) {
    final entries = snapshot?.endpoints ?? const <GatewayCatalogueEntry>[];
    for (final entry in entries) {
      if (entry.endpointId == profile.endpointId &&
          entry.gatewayId == profile.gatewayId &&
          entry.clientProfileId == profile.id) {
        return entry;
      }
    }
    return null;
  }

  List<DeGlitchServer> _filteredProfiles() {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return _profiles;
    return _profiles.where((profile) {
      return profile.name.toLowerCase().contains(query) ||
          profile.id.toLowerCase().contains(query) ||
          profile.country.toLowerCase().contains(query) ||
          profile.description.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return StreamBuilder<GatewayCatalogueSnapshot>(
      stream: _catalogueStream,
      builder: (context, snapshot) {
        final catalogue = snapshot.data;
        final selectedProfile = DeGlitchServerCatalogue.byId(_selectedProfileId);
        final gateway = _gatewayForProfile(catalogue, selectedProfile);
        final profiles = _filteredProfiles();

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(width < 900 ? 15 : 28, 22, width < 900 ? 15 : 28, 36),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1380),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            DgText('CONFIGURED VPN LOCATIONS', style: TextStyle(color: Color(0xFF7B91B8), fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
                            Gap(7),
                            DgText('Servers', style: TextStyle(color: _navy, fontSize: 27, fontWeight: FontWeight.w800, letterSpacing: -0.8)),
                            Gap(5),
                            DgText('Choose one of the three independent DēGlitch VPN gateways.', style: TextStyle(color: _muted, fontSize: 12)),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: DgUiText.translate(context, 'Refresh published gateway health'),
                        onPressed: _refreshCatalogue,
                        icon: const Icon(Icons.refresh_rounded, color: _blue),
                      ),
                    ],
                  ),
                  const Gap(18),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _SummaryPill(
                        label: 'VPN locations',
                        value: '${profiles.length}',
                      ),
                    ],
                  ),
                  const Gap(16),
                  _SharedGatewayPanel(
                    entry: gateway,
                    healthLoading: snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData,
                    catalogueError: snapshot.hasError ? snapshot.error.toString() : null,
                  ),
                  const Gap(12),
                  GatewayQualityPanel(
                    selectedEndpointId: selectedProfile.endpointId,
                    compact: true,
                    showRunButton: true,
                    showAutoConnect: true,
                  ),
                  const Gap(18),
                  Row(
                    children: [
                      const Expanded(
                        child: DgText('AVAILABLE VPN LOCATIONS', style: TextStyle(color: _navy, fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: .5)),
                      ),
                      DgText('${profiles.length} of ${_profiles.length}', style: const TextStyle(color: _muted, fontSize: 10, fontWeight: FontWeight.w700)),
                    ],
                  ),
                  const Gap(10),
                  SizedBox(
                    width: width < 680 ? double.infinity : 390,
                    child: TextField(
                      onChanged: (value) => setState(() => _query = value),
                      style: GoogleFonts.montserrat(
                          textStyle: TextStyle(
                            color: deglitchNavy,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          )
                      ),
                      decoration: InputDecoration(
                        hintText: DgUiText.translate(context, 'Search server locations…'),
                        hintStyle: GoogleFonts.montserrat(
                            textStyle: TextStyle(
                              color: deglitchNavy,
                              fontSize: 12,
                            )
                        ),
                        prefixIcon: const Icon(
                            Icons.search_rounded,
                            size: 18,
                          color: deglitchNavy,
                        ),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.9),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: const BorderSide(color: _line)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: const BorderSide(color: _line)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: const BorderSide(color: _blue, width: 1.4)),
                      ),
                    ),
                  ),
                  const Gap(14),
                  if (profiles.isEmpty)
                    const _EmptyProfilesPanel()
                  else
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final count = constraints.maxWidth >= 1180 ? 3 : constraints.maxWidth >= 720 ? 2 : 1;
                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: profiles.length,
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: count,
                            crossAxisSpacing: 13,
                            mainAxisSpacing: 13,
                            mainAxisExtent: 180,
                          ),
                          itemBuilder: (context, index) {
                            final profile = profiles[index];
                            final isSelected = profile.id == _selectedProfileId;
                            final isActive = _tunnelUp && profile.id == _activeProfileId;
                            final isBusy = _busyProfileId == profile.id;
                            return _ConnectionProfileCard(
                              profile: profile,
                              index: _profiles.indexOf(profile) + 1,
                              selected: isSelected,
                              recommended:
                                  _recommendations.current.value?.server.id ==
                                  profile.id,
                              active: isActive,
                              busy: isBusy,
                              canConnect: _nativeVpnAvailable,
                              tunnelStatusKnown: _statusKnown,
                              onSelect: () => _selectProfile(profile),
                              onConnect: isActive ? _disconnect : () => _connectProfile(profile),
                            );
                          },
                        );
                      },
                    ),
                  if (_statusError != null) ...[
                    const Gap(13),
                    _InlineMessage(
                      message: 'DēGlitch could not confirm the current connection state. Refresh the page or check the desktop connection service permissions.',
                      isError: true,
                    ),
                  ],
                  if (snapshot.hasError) ...[
                    const Gap(13),
                    _InlineMessage(
                      message: 'Connection health could not be refreshed. Your three server locations are still available. Try refreshing again.',
                      isError: false,
                    ),
                  ],
                  const Gap(16),
                  const _ProfilesFootnote(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SharedGatewayPanel extends StatelessWidget {
  const _SharedGatewayPanel({
    required this.entry,
    required this.healthLoading,
    required this.catalogueError,
  });

  final GatewayCatalogueEntry? entry;
  final bool healthLoading;
  final String? catalogueError;

  @override
  Widget build(BuildContext context) {
    final fresh = entry?.isHealthFresh() == true;
    final agentFresh = entry?.isAgentHealthFresh() == true;
    final statusColor = fresh || agentFresh ? const Color(0xFF18A66A) : const Color(0xFFE9A43A);
    final state = fresh
        ? 'FRESH HEALTH DATA'
        : agentFresh
            ? 'AGENT ONLINE · QUALITY DATA PENDING'
            : healthLoading
                ? 'CHECKING GATEWAY HEALTH'
                : 'NO FRESH HEALTH DATA';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFDFE9F5)),
        boxShadow: const [BoxShadow(color: Color(0x081E3B70), blurRadius: 16, offset: Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: const Color(0xFFEAF4FF), borderRadius: BorderRadius.circular(11)),
                child: const Icon(Icons.public_rounded, color: Color(0xFF087CF0)),
              ),
              const Gap(11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DgText(
                      entry == null ? 'Selected gateway' : '${entry!.displayName} gateway',
                      style: const TextStyle(color: Color(0xFF202F68), fontSize: 13, fontWeight: FontWeight.w800),
                    ),
                    const Gap(3),
                    const DgText(
                      'Connection location and latest published health',
                      style: TextStyle(color: Color(0xFF7889A8), fontSize: 10),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(color: statusColor.withValues(alpha: .10), borderRadius: BorderRadius.circular(8)),
                child: DgText(state, style: TextStyle(color: statusColor, fontSize: 8, fontWeight: FontWeight.w800, letterSpacing: .3)),
              ),
            ],
          ),
          const Gap(16),
          Wrap(
            spacing: 26,
            runSpacing: 13,
            children: [
              _SharedMetric(label: 'LATENCY', value: fresh && entry?.latencyMs != null ? '${entry!.latencyMs!.toStringAsFixed(0)} ms' : '—'),
              _SharedMetric(label: 'PACKET LOSS', value: fresh && entry?.packetLossPercent != null ? '${entry!.packetLossPercent!.toStringAsFixed(2)}%' : '—'),
              _SharedMetric(label: 'JITTER', value: fresh && entry?.jitterMs != null ? '${entry!.jitterMs!.toStringAsFixed(0)} ms' : '—'),
              _SharedMetric(label: 'THROUGHPUT', value: fresh && entry?.throughputMbps != null ? '${entry!.throughputMbps!.toStringAsFixed(1)} Mbps' : '—'),
              _SharedMetric(label: 'ACTIVE TUNNELS', value: agentFresh && entry?.activeTunnelCount != null ? '${entry!.activeTunnelCount}' : '—'),
            ],
          ),
          const Gap(11),
          DgText(
            entry == null
                ? (catalogueError == null
                    ? 'No fresh health observation is available for this location. The local WireGuard profile remains available.'
                    : 'Gateway health is temporarily unavailable. Local server locations do not depend on this service.')
                : '${entry!.displayName} · ${entry!.city}, ${entry!.country} · Updated: ${entry!.healthObservedAt?.toLocal() ?? 'not reported'}',
            style: const TextStyle(color: Color(0xFF91A0B9), fontSize: 9, height: 1.45),
          ),
        ],
      ),
    );
  }
}

class _ConnectionProfileCard extends StatelessWidget {
  const _ConnectionProfileCard({
    required this.profile,
    required this.index,
    required this.selected,
    required this.recommended,
    required this.active,
    required this.busy,
    required this.canConnect,
    required this.tunnelStatusKnown,
    required this.onSelect,
    required this.onConnect,
  });

  final DeGlitchServer profile;
  final int index;
  final bool recommended;
  final bool selected;
  final bool active;
  final bool busy;
  final bool canConnect;
  final bool tunnelStatusKnown;
  final VoidCallback onSelect;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    final title = profile.name;
    final status = active
        ? 'CONNECTED'
        : recommended
            ? 'RECOMMENDED'
        : selected
            ? 'SELECTED'
            : 'AVAILABLE';

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
            color: active ?
            const Color(0xFF8ADBB8) :
            selected ? const Color(0xFF9CCFFF) :
            const Color(0xFFDFE9F5),
            width: active || selected ? 1.3 : 1
        ),
        boxShadow: const [
          BoxShadow(
              color: Color(0x081E3B70),
              blurRadius: 15,
              offset: Offset(0, 5)
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                    color: const Color(0xFFEAF4FF),
                    borderRadius: BorderRadius.circular(11)
                ),
                alignment: Alignment.center,
                child: Text(profile.flag, style: const TextStyle(fontSize: 21)),
              ),
              const Gap(10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DgText(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF202F68), fontSize: 12, fontWeight: FontWeight.w800)),
                    const Gap(3),
                    DgText('${profile.city}, ${profile.country} · Dual-stack WireGuard', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF7889A8), fontSize: 9)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                decoration: BoxDecoration(color: active ? const Color(0xFFE8F8F0) : selected ? const Color(0xFFEAF4FF) : const Color(0xFFF3F6FB), borderRadius: BorderRadius.circular(7)),
                child: DgText(status, style: TextStyle(color: active ? const Color(0xFF168D62) : selected ? const Color(0xFF087CF0) : const Color(0xFF8797B2), fontSize: 8, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const Spacer(),
          DgText(
              profile.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: Color(0xFF7889A8),
                  fontSize: 10,
                  height: 1.4
              )
          ),
          Row(
            children: [
              const Icon(Icons.vpn_key_rounded, size: 12, color: Color(0xFF91A0B9)),
              const Gap(6),
              Expanded(
                child: DgText('Client address  ${profile.ipv4Cidr}', style: const TextStyle(color: Color(0xFF91A0B9), fontSize: 8.5), maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              DgText('LOCATION $index / ${DeGlitchServerCatalogue.servers.length}', style: const TextStyle(color: Color(0xFF9AA8C0), fontSize: 8, fontWeight: FontWeight.w800)),
            ],
          ),
          const Gap(12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: busy || selected ? null : onSelect,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF6E5BC7),
                    side: const BorderSide(color: Color(0xFFDADFF2)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    minimumSize: Size.zero,
                  ),
                  child: DgText(selected ? 'Selected' : 'Select', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
                ),
              ),
              const Gap(8),
              Expanded(
                child: FilledButton(
                  onPressed: !canConnect || busy ? null : onConnect,
                  style: FilledButton.styleFrom(
                    backgroundColor: active ? const Color(0xFFCB4D59) : const Color(0xFF087CF0),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    minimumSize: Size.zero,
                  ),
                  child: DgText(
                    busy ? 'Working…' : active ? 'Disconnect' : _activeLabel,
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
          if (!canConnect)
            const Padding(
              padding: EdgeInsets.only(top: 7),
              child: DgText('Open the native DēGlitch app to control the device VPN.', style: TextStyle(color: Color(0xFF98A7BF), fontSize: 8.5)),
            )
          else if (!tunnelStatusKnown && !busy)
            const Padding(
              padding: EdgeInsets.only(top: 7),
              child: DgText('Tunnel status is checked when you start or stop a connection.', style: TextStyle(color: Color(0xFF98A7BF), fontSize: 8.5)),
            ),
        ],
      ),
    );
  }

  String get _activeLabel => active ? 'Disconnect' : 'Connect';
}

class _SharedMetric extends StatelessWidget {
  const _SharedMetric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 105,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DgText(label, style: const TextStyle(color: Color(0xFF9AA8C0), fontSize: 8, fontWeight: FontWeight.w700)),
            const Gap(5),
            DgText(value, style: const TextStyle(color: Color(0xFF202F68), fontSize: 12, fontWeight: FontWeight.w800)),
          ],
        ),
      );
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFFDFE9F5)), borderRadius: BorderRadius.circular(10)),
        child: RichText(
          text: TextSpan(
            style: DefaultTextStyle.of(context).style,
            children: [
              TextSpan(text: '${DgUiText.translate(context, label)}  ', style: const TextStyle(color: Color(0xFF7889A8), fontSize: 10)),
              TextSpan(text: DgUiText.translate(context, value), style: const TextStyle(color: Color(0xFF202F68), fontSize: 12, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      );
}

class _InlineMessage extends StatelessWidget {
  const _InlineMessage({required this.message, required this.isError});
  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: isError ? const Color(0xFFFFF1F1) : const Color(0xFFEAF4FF),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: isError ? const Color(0xFFF3C6C8) : const Color(0xFFD8E9FB)),
        ),
        child: DgText(message, style: TextStyle(color: isError ? const Color(0xFFB84249) : const Color(0xFF56739B), fontSize: 10, height: 1.45)),
      );
}

class _EmptyProfilesPanel extends StatelessWidget {
  const _EmptyProfilesPanel();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.all(38),
        child: Center(child: DgText('No server locations match your search.', style: TextStyle(color: Color(0xFF7889A8), fontSize: 11))),
      );
}

class _ProfilesFootnote extends StatelessWidget {
  const _ProfilesFootnote();

  @override
  Widget build(BuildContext context) => const DgText(
        'Your three independent VPN gateways are managed by DēGlitch. Available locations and connection health are refreshed as network services become available. Only the installed DēGlitch app can start or stop the device connection.',
        style: TextStyle(color: Color(0xFF98A7BF), fontSize: 9, height: 1.55),
      );
}
