import 'package:de_glitch/model/de_glitch_server.dart';
import 'package:de_glitch/services/gateway_catalogue_service.dart';
import 'package:de_glitch/services/wireguard_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_wireguard/flutter_wireguard.dart' as wg;

class SuperWebServers extends StatefulWidget {
  const SuperWebServers({super.key});

  @override
  State<SuperWebServers> createState() => _SuperWebServersState();
}

class _SuperWebServersState extends State<SuperWebServers> {
  static const _navy = Color(0xFF202F68);
  static const _blue = Color(0xFF087CF0);
  static const _muted = Color(0xFF7889A8);
  static const _line = Color(0xFFDFE9F5);

  late Stream<GatewayCatalogueSnapshot> _catalogueStream;
  String _query = '';
  String _region = 'All';
  bool _connecting = false;
  String? _activeProfileId;

  bool get _nativeVpnAvailable => !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
       defaultTargetPlatform == TargetPlatform.iOS ||
       defaultTargetPlatform == TargetPlatform.windows);

  bool get _requiresStrictWindowsStatus =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  @override
  void initState() {
    super.initState();
    _catalogueStream = GatewayCatalogueService().watchPublished();
  }

  Future<void> _refresh() async {
    setState(() => _catalogueStream = GatewayCatalogueService().watchPublished());
  }

  String? _profileIdFor(GatewayCatalogueEntry entry) {
    final mappedProfileId = entry.clientProfileId;
    if (mappedProfileId == null ||
        !DeGlitchServerCatalogue.containsId(mappedProfileId)) {
      return null;
    }
    return mappedProfileId;
  }

  Future<void> _connect(GatewayCatalogueEntry entry) async {
    if (!_nativeVpnAvailable || _connecting) return;
    final profileId = _profileIdFor(entry);
    if (profileId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('This published gateway has no matching installed device profile.'),
      ));
      return;
    }
    setState(() => _connecting = true);
    try {
      final wireGuard = WireGuardService.instance;
      await wireGuard.connectToServer(
        profileId,
        strictStatus: _requiresStrictWindowsStatus,
      );
      final status = _requiresStrictWindowsStatus
          ? await wireGuard.getStatusStrict()
          : await wireGuard.getStatus();
      if (_requiresStrictWindowsStatus &&
          status?.state != wg.TunnelState.up) {
        throw StateError(
          'Windows did not confirm that the DēGlitch tunnel is running.',
        );
      }
      if (!mounted) return;
      setState(() => _activeProfileId =
          status?.state == wg.TunnelState.up ? profileId : null);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(status?.state == wg.TunnelState.up
            ? 'DēGlitch tunnel started for ${entry.displayName}.'
            : 'Connection requested. Tunnel status is not yet confirmed.'),
      ));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Could not connect: $error'),
      ));
    } finally {
      if (mounted) setState(() => _connecting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // The same desktop/tablet catalogue layout is used across form factors.
    // Native Android/iOS tablets and the Windows desktop app expose Connect
    // where a published endpoint maps to an installed local WireGuard profile;
    // browser sessions remain read-only.
    final width = MediaQuery.sizeOf(context).width;
    return StreamBuilder<GatewayCatalogueSnapshot>(
      stream: _catalogueStream,
      builder: (context, snapshot) {
        final entries = snapshot.data?.endpoints ?? const <GatewayCatalogueEntry>[];
        final regions = <String>{'All', ...entries.map((e) => e.region)}.toList()..sort();
        final visible = entries.where((entry) {
          final matchesQuery = _query.isEmpty ||
              entry.displayName.toLowerCase().contains(_query.toLowerCase()) ||
              entry.country.toLowerCase().contains(_query.toLowerCase()) ||
              entry.city.toLowerCase().contains(_query.toLowerCase());
          final matchesRegion = _region == 'All' || entry.region == _region;
          return matchesQuery && matchesRegion;
        }).toList()
          ..sort((a, b) {
            final aFresh = a.isHealthFresh();
            final bFresh = b.isHealthFresh();
            if (aFresh != bFresh) return aFresh ? -1 : 1;
            return (a.latencyMs ?? double.infinity)
                .compareTo(b.latencyMs ?? double.infinity);
          });

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(width < 900 ? 15 : 28, 22, width < 900 ? 15 : 28, 36),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1340),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('GATEWAY CATALOGUE', style: TextStyle(color: Color(0xFF7B91B8), fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
                            SizedBox(height: 7),
                            Text('Servers', style: TextStyle(color: _navy, fontSize: 27, fontWeight: FontWeight.w800, letterSpacing: -0.8)),
                            SizedBox(height: 5),
                            Text('Compare published gateways and their latest reported health.', style: TextStyle(color: _muted, fontSize: 12)),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Refresh gateway catalogue',
                        onPressed: _refresh,
                        icon: const Icon(Icons.refresh_rounded, color: _blue),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (snapshot.hasError)
                    _ErrorPanel(message: 'The published gateway catalogue could not be loaded: ${snapshot.error}', onRetry: _refresh)
                  else if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData)
                    const _LoadingPanel()
                  else ...[
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _SummaryPill(label: 'Published endpoints', value: '${entries.length}'),
                        _SummaryPill(label: 'Independent gateways', value: '${snapshot.data?.independentGatewayCount ?? 0}'),
                        _SummaryPill(label: 'Rankable gateways', value: '${snapshot.data?.rankableGatewayCount ?? 0}'),
                      ],
                    ),
                    const SizedBox(height: 17),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        SizedBox(
                          width: width < 680 ? double.infinity : 320,
                          child: TextField(
                            onChanged: (value) => setState(() => _query = value.trim()),
                            decoration: InputDecoration(
                              hintText: 'Search gateway or country…',
                              prefixIcon: const Icon(Icons.search_rounded, size: 18),
                              filled: true,
                              fillColor: Colors.white,
                              isDense: true,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: const BorderSide(color: _line)),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: const BorderSide(color: _line)),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: width < 680 ? double.infinity : 210,
                          child: DropdownButtonFormField<String>(
                            initialValue: regions.contains(_region) ? _region : 'All',
                            decoration: InputDecoration(
                              labelText: 'Region',
                              isDense: true,
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: const BorderSide(color: _line)),
                            ),
                            items: [
                              for (final region in regions)
                                DropdownMenuItem(value: region, child: Text(region)),
                            ],
                            onChanged: (value) => setState(() => _region = value ?? 'All'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (visible.isEmpty)
                      const _EmptyPanel()
                    else
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final columns = constraints.maxWidth >= 1120 ? 3 : constraints.maxWidth >= 720 ? 2 : 1;
                          return GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: visible.length,
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: columns,
                              crossAxisSpacing: 13,
                              mainAxisSpacing: 13,
                              mainAxisExtent: 204,
                            ),
                            itemBuilder: (context, index) => _GatewayCard(
                              entry: visible[index],
                              canConnect: _nativeVpnAvailable &&
                                  _profileIdFor(visible[index]) != null,
                              connecting: _connecting,
                              connected: _activeProfileId != null &&
                                  _profileIdFor(visible[index]) == _activeProfileId,
                              onConnect: () => _connect(visible[index]),
                            ),
                          );
                        },
                      ),
                  ],
                  const SizedBox(height: 15),
                  const _BrowserCapabilityNote(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GatewayCard extends StatelessWidget {
  const _GatewayCard({
    required this.entry,
    required this.canConnect,
    required this.connecting,
    required this.connected,
    required this.onConnect,
  });

  final GatewayCatalogueEntry entry;
  final bool canConnect;
  final bool connecting;
  final bool connected;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    final fresh = entry.isHealthFresh();
    final rankable = entry.isRankable();
    final statusColor = rankable ? const Color(0xFF18A66A) : const Color(0xFFE9A43A);
    final latency = entry.latencyMs;
    final loss = entry.packetLossPercent;
    final jitter = entry.jitterMs;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFDFE9F5)),
        boxShadow: const [BoxShadow(color: Color(0x0A1E3B70), blurRadius: 16, offset: Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(color: const Color(0xFFEAF4FF), borderRadius: BorderRadius.circular(11)),
                child: const Icon(Icons.public_rounded, color: Color(0xFF087CF0)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.displayName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF202F68), fontSize: 12, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text('${entry.city}, ${entry.country}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF7889A8), fontSize: 9)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(color: rankable ? const Color(0xFFE8F8F0) : const Color(0xFFFFF4DF), borderRadius: BorderRadius.circular(7)),
                child: Text(rankable ? 'ELIGIBLE' : fresh ? 'LIMITED' : 'NO FRESH DATA', style: TextStyle(color: statusColor, fontSize: 8, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              _Metric(label: 'LATENCY', value: latency == null || !fresh ? '—' : '${latency.toStringAsFixed(0)} ms'),
              _Metric(label: 'PACKET LOSS', value: loss == null || !fresh ? '—' : '${loss.toStringAsFixed(2)}%'),
              _Metric(label: 'JITTER', value: jitter == null || !fresh ? '—' : '${jitter.toStringAsFixed(0)} ms'),
            ],
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${entry.protocol.toUpperCase()} · ${entry.operationalStatus}',
                  style: const TextStyle(color: Color(0xFF8797B2), fontSize: 9),
                ),
              ),
              TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(entry.displayName),
                    content: Text(
                      'Gateway: ${entry.gatewayId}\nEndpoint: ${entry.endpointId}\nLocation: ${entry.city}, ${entry.country}\nProtocol: ${entry.protocol}\nHealth observation: ${entry.healthObservedAt?.toLocal() ?? 'Not available'}\n\n${canConnect ? 'Native tunnel control is available when this endpoint matches an installed device profile.' : 'A browser cannot start an operating-system VPN tunnel. Connect from a supported DēGlitch device.'}',
                    ),
                    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
                  ),
                ),
                child: const Text('Details'),
              ),
              if (canConnect)
                FilledButton.tonal(
                  onPressed: connecting || connected ? null : onConnect,
                  child: Text(connected ? 'Connected' : connecting ? 'Connecting…' : 'Connect'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Color(0xFF9AA8C0), fontSize: 8, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(color: Color(0xFF202F68), fontSize: 12, fontWeight: FontWeight.w800)),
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
              TextSpan(text: '$label  ', style: const TextStyle(color: Color(0xFF7889A8), fontSize: 10)),
              TextSpan(text: value, style: const TextStyle(color: Color(0xFF202F68), fontSize: 12, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      );
}

class _BrowserCapabilityNote extends StatelessWidget {
  const _BrowserCapabilityNote();

  @override
  Widget build(BuildContext context) => const Text(
        'Gateway health is read from published DēGlitch observations. Browser sessions are read-only for VPN tunnels; a native tablet can connect only when a published endpoint maps to an installed local profile.',
        style: TextStyle(color: Color(0xFF98A7BF), fontSize: 10, height: 1.5),
      );
}

class _LoadingPanel extends StatelessWidget {
  const _LoadingPanel();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator(color: Color(0xFF087CF0))),
      );
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFFDFE9F5)), borderRadius: BorderRadius.circular(13)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message, style: const TextStyle(color: Color(0xFFB84249), fontSize: 11)),
            Align(alignment: Alignment.centerRight, child: TextButton(onPressed: onRetry, child: const Text('Retry'))),
          ],
        ),
      );
}

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.all(38),
        child: Center(child: Text('No published gateways match the current filters.', style: TextStyle(color: Color(0xFF7889A8), fontSize: 11))),
      );
}
