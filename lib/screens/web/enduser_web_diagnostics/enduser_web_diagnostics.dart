import 'package:de_glitch/constants/colors/colors.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../services/activity_aware_diagnostics_service.dart';
import '../../../services/android_network_probe_service.dart';
import '../../../services/connectivity_preferences_service.dart';
import '../../../services/dg_ui_text.dart';
import '../../../services/gateway_catalogue_service.dart';
import '../../../widgets/deglitch_brand.dart';
import '../../../widgets/gateway_quality_panel.dart';

class EndUserWebDiagnostics extends StatefulWidget {
  const EndUserWebDiagnostics({super.key});

  @override
  State<EndUserWebDiagnostics> createState() => _EndUserWebDiagnosticsState();
}

class _EndUserWebDiagnosticsState extends State<EndUserWebDiagnostics> {
  static const _navy = Color(0xFF202F68);
  static const _blue = Color(0xFF087CF0);
  static const _muted = Color(0xFF7889A8);
  static const _deep = Color(0xFF14275B);

  late Stream<GatewayCatalogueSnapshot> _catalogueStream;
  DateTime _refreshedAt = DateTime.now();
  ActivityAwareDiagnosticsResult? _deviceResult =
      ActivityAwareDiagnosticsService.latestResult.value;
  AndroidPublicEgressCheck? _egressResult;
  bool _isRunning = false;
  String? _runError;

  bool get _nativeProbeAvailable =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.windows);

  @override
  void initState() {
    super.initState();
    ActivityAwareDiagnosticsService.latestResult.addListener(
      _onSharedDiagnosticsChanged,
    );
    _catalogueStream = GatewayCatalogueService().watchPublished();
  }

  @override
  void dispose() {
    ActivityAwareDiagnosticsService.latestResult.removeListener(
      _onSharedDiagnosticsChanged,
    );
    super.dispose();
  }

  void _onSharedDiagnosticsChanged() {
    final result = ActivityAwareDiagnosticsService.latestResult.value;
    if (!mounted || result == null || identical(result, _deviceResult)) return;
    setState(() {
      _deviceResult = result;
      _refreshedAt = result.completedAtUtc.toLocal();
      _runError = null;
    });
  }

  Future<void> _refresh() async {
    setState(() {
      _refreshedAt = DateTime.now();
      _catalogueStream = GatewayCatalogueService().watchPublished();
    });
  }

  Future<void> _runDeviceDiagnostics() async {
    if (!_nativeProbeAvailable || _isRunning) return;

    setState(() {
      _isRunning = true;
      _runError = null;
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
        debugPrint('Public egress lookup unavailable: $error');
      }

      if (!mounted) return;
      setState(() {
        _deviceResult = result;
        _egressResult = egress;
        _refreshedAt = DateTime.now();
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: DgText(DgUiText.translate(context, 'Device diagnostics completed. Public-path tests are separate from gateway-agent health.')),
            backgroundColor: _deep,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(18),
          ),
        );
    } catch (_) {
      if (!mounted) return;
      setState(() => _runError = 'The requested device checks could not complete. Check your internet connection and try again.');
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: DgText(DgUiText.translate(context, 'Device diagnostics could not complete. Check your internet connection and try again.')),
            backgroundColor: red,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(18),
          ),
        );
    } finally {
      if (mounted) setState(() => _isRunning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return StreamBuilder<GatewayCatalogueSnapshot>(
      stream: _catalogueStream,
      builder: (context, snapshot) {
        final entries =
            snapshot.data?.endpoints ?? const <GatewayCatalogueEntry>[];
        final fresh = entries.where((entry) => entry.isHealthFresh()).toList();
        final freshAgent = entries
            .where((entry) => entry.isAgentHealthFresh())
            .toList();
        final freshAgentGatewayCount = freshAgent
            .map((entry) => entry.gatewayId)
            .toSet()
            .length;
        final rankable = entries.where((entry) => entry.isRankable()).toList();
        final best = [...rankable]
          ..sort(
            (a, b) => (a.latencyMs ?? double.infinity).compareTo(
              b.latencyMs ?? double.infinity,
            ),
          );

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            width < 900 ? 15 : 28,
            22,
            width < 900 ? 15 : 28,
            36,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1320),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            DgText(
                              'NETWORK OBSERVABILITY',
                              style: TextStyle(
                                color: Color(0xFF7B91B8),
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.5,
                              ),
                            ),
                            Gap(7),
                            DgText(
                              'Diagnostics',
                              style: TextStyle(
                                color: _navy,
                                fontSize: 27,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.8,
                              ),
                            ),
                            Gap(5),
                            DgText(
                              'Run a bounded test of this device network path and review published gateway health separately.',
                              style: TextStyle(color: _muted, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      if (_nativeProbeAvailable)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: FilledButton.icon(
                            onPressed: _isRunning ? null : _runDeviceDiagnostics,
                            style: FilledButton.styleFrom(
                              backgroundColor: deglitchNavy,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: const Color(0xFFB8C1D1),
                              disabledForegroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(9),
                              ),
                            ),
                            icon: _isRunning
                                ? SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: SpinKitChasingDots(
                                      color: deglitchNavy,
                                      size: 20,
                                    ),
                                  )
                                : const Icon(
                                    Icons.play_arrow_rounded,
                                    size: 17,
                                  ),
                            label: DgText(
                              _isRunning ? 'Running tests…' : 'Run device tests',
                              style: GoogleFonts.montserrat(
                                  textStyle: TextStyle(
                                    color: _isRunning ? deglitchNavy : background,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500
                                  )
                              ),
                            ),
                          ),
                        ),
                      IconButton(
                        tooltip: DgUiText.translate(context, 'Refresh gateway observations'),
                        onPressed: _refresh,
                        icon: const Icon(
                          Icons.refresh_rounded,
                          color: _blue,
                        ),
                      ),
                    ],
                  ),
                  if (_nativeProbeAvailable) ...[
                    const Gap(8),
                    const DgText(
                      'The test sends small DNS and UDP probes, opens TCP/HTTPS checks, transfers generated test bytes to Cloudflare, and asks IPify for the public egress address. No browsing content is inspected.',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 10,
                        height: 1.5,
                      ),
                    ),
                  ],
                  const Gap(18),
                  GatewayQualityPanel(
                    compact: false,
                    showRunButton: true,
                    showAutoConnect: false,
                  ),
                  const Gap(18),
                  if (_isRunning) ...[
                    const LinearProgressIndicator(
                        minHeight: 3,
                      backgroundColor: grey,
                      color: _deep,
                    ),
                    const Gap(8),
                    const DgText(
                      'Running foreground tests. Keep DēGlitch open until the test completes.',
                      style: TextStyle(color: _muted, fontSize: 10),
                    ),
                    const Gap(14),
                  ],
                  if (_runError != null) ...[
                    _DiagnosticNotice(
                      title: 'The last device test did not complete',
                      message: _runError!,
                      isError: true,
                    ),
                    const Gap(14),
                  ],
                  if (_deviceResult != null) ...[
                    _DeviceDiagnosticsPanel(
                      result: _deviceResult!,
                      egress: _egressResult,
                    ),
                    const Gap(18),
                  ],
                  if (snapshot.hasError)
                    _DiagnosticNotice(
                      title: 'Gateway observations are unavailable',
                      message: '${snapshot.error}',
                      isError: true,
                    )
                  else if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData)
                    const Padding(
                      padding: EdgeInsets.all(40),
                      child: Center(
                        child: SpinKitChasingDots(
                          color: _blue,
                          size: 30,
                        ),
                      ),
                    )
                  else ...[
                    const DgText(
                      'PUBLISHED GATEWAY HEALTH',
                      style: TextStyle(
                        color: Color(0xFF7B91B8),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const Gap(10),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = constraints.maxWidth >= 1120
                            ? 4
                            : constraints.maxWidth >= 680
                                ? 2
                                : 1;
                        return GridView.count(
                          crossAxisCount: columns,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: columns == 4 ? 2.75 : 5.8,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          children: [
                            _DiagnosticMetric(
                              title: 'Published endpoints',
                              value: '${entries.length}',
                              icon: Icons.public_rounded,
                            ),
                            _DiagnosticMetric(
                              title: 'Fresh quality observations',
                              value: '${fresh.length}',
                              icon: Icons.query_stats_rounded,
                            ),
                            _DiagnosticMetric(
                              title: 'Fresh agent heartbeats',
                              value: '$freshAgentGatewayCount',
                              icon: Icons.monitor_heart_outlined,
                            ),
                            _DiagnosticMetric(
                              title: 'Recommendation eligible',
                              value: '${rankable.length}',
                              icon: Icons.verified_outlined,
                            ),
                          ],
                        );
                      },
                    ),
                    const Gap(16),
                    if (best.isNotEmpty)
                      _BestGatewayPanel(entry: best.first)
                    else if (fresh.isNotEmpty)
                      const _DiagnosticNotice(
                        title: 'Fresh observations are not yet recommendation-eligible',
                        message:
                            'Recent gateway quality observations exist, but no gateway currently meets every recommendation requirement. DēGlitch needs fresh latency, packet-loss and jitter values and an eligible online endpoint before it can recommend a gateway.',
                      )
                    else if (freshAgent.isNotEmpty)
                      const _DiagnosticNotice(
                        title: 'Gateway agent is reporting; quality measurements are pending',
                        message:
                            'At least one gateway has a fresh agent heartbeat. Latency, packet loss and jitter are a separate quality-measurement feed and are not available yet, so DēGlitch will not estimate them.',
                      )
                    else
                      const _DiagnosticNotice(
                        title: 'No gateway currently has sufficient fresh measurements',
                        message:
                            'No current gateway quality observation or fresh agent heartbeat is available. DēGlitch will not estimate latency, packet loss or jitter. Device-path tests above are reported separately.',
                      ),
                    const Gap(16),
                    _DiagnosticTable(entries: entries),
                  ],
                  const Gap(14),
                  _BrowserLimitationsNote(
                    refreshedAt: _refreshedAt,
                    nativeProbeAvailable: _nativeProbeAvailable,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DeviceDiagnosticsPanel extends StatelessWidget {
  const _DeviceDiagnosticsPanel({required this.result, required this.egress});

  final ActivityAwareDiagnosticsResult result;
  final AndroidPublicEgressCheck? egress;

  @override
  Widget build(BuildContext context) {
    final base = result.baseWindow;
    final completed = result.completedAtUtc.toLocal();
    final https = base.httpsStatusCode?.toString() ?? 'Not reported';
    final egressIp = egress?.ipv4 ?? egress?.ipv6;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFDFE9F5)),
        borderRadius: BorderRadius.circular(15),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08244779),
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
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DgText(
                      'DEVICE NETWORK TEST',
                      style: TextStyle(
                        color: Color(0xFF7B91B8),
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.3,
                      ),
                    ),
                    Gap(5),
                    DgText(
                      'Latest measured results',
                      style: TextStyle(
                        color: Color(0xFF202F68),
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const _ResultTag(text: 'COMPLETED'),
            ],
          ),
          const Gap(7),
          DgText(
            'Activity test profile: ${result.activity} · Completed ${completed.toString()} · ${ActivityAwareDiagnosticsService.methodVersion}',
            style: const TextStyle(color: Color(0xFF7889A8), fontSize: 9),
          ),
          const Gap(15),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 900
                  ? 4
                  : constraints.maxWidth > 560
                      ? 2
                      : 1;
              return GridView.count(
                crossAxisCount: columns,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: columns == 4
                    ? 2.5
                    : columns == 2
                        ? 2.7
                        : 4.4,
                children: [
                  _DeviceResultTile(
                    label: 'Public STUN RTT · median',
                    value: _formatMs(result.udpRttMedianMs),
                    detail: 'stun.l.google.com:19302',
                  ),
                  _DeviceResultTile(
                    label: 'STUN request loss',
                    value: result.udpProbeLossPct == null
                        ? 'Not reported'
                        : '${result.udpProbeLossPct!.toStringAsFixed(2)}%',
                    detail:
                        '${result.udpProbeResponses}/${result.udpProbeAttempts} replies',
                  ),
                  _DeviceResultTile(
                    label: 'STUN RTT variation',
                    value: _formatMs(result.udpRttVariationMs),
                    detail: 'Mean adjacent successful RTT delta',
                  ),
                  _DeviceResultTile(
                    label: 'DNS response',
                    value: base.features.dnsRttMeanMs == null
                        ? 'Not reported'
                        : _formatMs(base.features.dnsRttMeanMs),
                    detail:
                        '${base.dnsQueriesSucceeded}/${base.dnsQueriesSent} queries to 1.1.1.1',
                  ),
                  _DeviceResultTile(
                    label: 'TCP connect',
                    value: _formatMs(base.tcpConnectMs),
                    detail:
                        '1.1.1.1:443 · ${base.tcpConnected ? 'Connected' : 'Failed'}',
                  ),
                  _DeviceResultTile(
                    label: 'HTTPS check',
                    value: base.httpsTotalMs == null
                        ? 'Not reported'
                        : _formatMs(base.httpsTotalMs),
                    detail: 'www.gstatic.com/generate_204 · HTTP $https',
                  ),
                  _DeviceResultTile(
                    label: 'Cloudflare download',
                    value: _formatMbps(result.downloadMbps),
                    detail: '${_formatBytes(result.downloadBytes)} transferred',
                  ),
                  _DeviceResultTile(
                    label: 'Cloudflare upload',
                    value: _formatMbps(result.uploadMbps),
                    detail:
                        '${_formatBytes(result.uploadBytes)} generated test bytes',
                  ),
                  _DeviceResultTile(
                    label: 'Observed public egress',
                    value: egressIp ?? 'Not reported',
                    detail: egress?.checkedAtUtc.toLocal().toString() ??
                        egress?.ipv4Error ??
                        egress?.ipv6Error ??
                        'IPify lookup unavailable',
                  ),
                ],
              );
            },
          ),
          const Gap(12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: const Color(0xFFF2F7FD),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const DgText(
              'Measurement scope: these values describe the current Windows/Android operating-system network path at test time. If a full-tunnel VPN is active, traffic is expected to follow that route, but these public probes do not directly measure the DēGlitch gateway agent. STUN request loss is not universal IP packet loss; RTT variation is not RTP jitter; Cloudflare throughput is a bounded speed-test transfer, not a continuous traffic rate.',
              style: TextStyle(
                color: Color(0xFF697E9E),
                fontSize: 9,
                height: 1.5,
              ),
            ),
          ),
          if (result.warnings.isNotEmpty) ...[
            const Gap(12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8EA),
                border: Border.all(color: const Color(0xFFF2E0BC)),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const DgText(
                    'Test warnings',
                    style: TextStyle(
                      color: Color(0xFF88652B),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Gap(5),
                  for (final warning in result.warnings)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: DgText(
                        '• $warning',
                        style: const TextStyle(
                          color: Color(0xFF88652B),
                          fontSize: 9,
                          height: 1.4,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  static String _formatMs(double? value) =>
      value == null ? 'Not reported' : '${value.toStringAsFixed(1)} ms';

  static String _formatMbps(double? value) =>
      value == null ? 'Not reported' : '${value.toStringAsFixed(2)} Mbps';

  static String _formatBytes(int? value) {
    if (value == null) return 'Bytes not reported';
    if (value < 1024) return '$value B';
    if (value < 1024 * 1024) {
      return '${(value / 1024).toStringAsFixed(1)} KB';
    }
    return '${(value / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}

class _DeviceResultTile extends StatelessWidget {
  const _DeviceResultTile({
    required this.label,
    required this.value,
    required this.detail,
  });

  final String label;
  final String value;
  final String detail;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FBFF),
          border: Border.all(color: const Color(0xFFE4EDF8)),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            DgText(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFF7C8EAD), fontSize: 9),
            ),
            const Gap(5),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: DgText(
                value,
                style: const TextStyle(
                  color: Color(0xFF202F68),
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const Gap(3),
            DgText(
              detail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFF8A99B3), fontSize: 8),
            ),
          ],
        ),
      );
}

class _ResultTag extends StatelessWidget {
  const _ResultTag({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFE9F8F1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: DgText(
          text,
          style: const TextStyle(
            color: Color(0xFF16865A),
            fontSize: 8,
            fontWeight: FontWeight.w800,
            letterSpacing: .6,
          ),
        ),
      );
}

class _DiagnosticMetric extends StatelessWidget {
  const _DiagnosticMetric({
    required this.title,
    required this.value,
    required this.icon,
  });
  final String title;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFDFE9F5)),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF087CF0), size: 21),
            const Gap(11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DgText(
                    title,
                    style: const TextStyle(
                      color: Color(0xFF7889A8),
                      fontSize: 9,
                    ),
                  ),
                  const Gap(4),
                  DgText(
                    value,
                    style: const TextStyle(
                      color: Color(0xFF202F68),
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _BestGatewayPanel extends StatelessWidget {
  const _BestGatewayPanel({required this.entry});
  final GatewayCatalogueEntry entry;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF101C4D), Color(0xFF142862)],
          ),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const DgText(
              'LOWEST-LATENCY ELIGIBLE GATEWAY',
              style: TextStyle(
                color: Color(0xFF9CC8EF),
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
              ),
            ),
            const Gap(8),
            DgText(
              entry.displayName,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Gap(4),
            DgText(
              '${entry.city}, ${entry.country}',
              style: const TextStyle(color: Color(0xFFB2C5E6), fontSize: 11),
            ),
            const Gap(14),
            Wrap(
              spacing: 26,
              runSpacing: 10,
              children: [
                _HeroValue(
                  label: 'Gateway latency',
                  value: '${entry.latencyMs?.toStringAsFixed(1) ?? '—'} ms',
                ),
                _HeroValue(
                  label: 'Gateway packet loss',
                  value: '${entry.packetLossPercent?.toStringAsFixed(2) ?? '—'}%',
                ),
                _HeroValue(
                  label: 'Gateway jitter',
                  value: '${entry.jitterMs?.toStringAsFixed(1) ?? '—'} ms',
                ),
              ],
            ),
          ],
        ),
      );
}

class _HeroValue extends StatelessWidget {
  const _HeroValue({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DgText(
            label,
            style: const TextStyle(color: Color(0xFF9DB2D6), fontSize: 9),
          ),
          const Gap(3),
          DgText(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      );
}

class _DiagnosticTable extends StatelessWidget {
  _DiagnosticTable({required this.entries});
  final List<GatewayCatalogueEntry> entries;

  String _number(double? value, String suffix, {int decimals = 1}) =>
      value == null ? '—' : '${value.toStringAsFixed(decimals)}$suffix';

  String _timestamp(DateTime? value) =>
      value == null ? 'Not reported' : value.toLocal().toString();
  final ScrollController _scrollController = ScrollController();

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return const _DiagnosticNotice(
        title: 'No published gateway entries',
        message:
            'No enabled, published gateways were returned by the catalogue.',
      );
    }
    final rows = [...entries]
      ..sort((a, b) => a.displayName.compareTo(b.displayName));
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFDFE9F5)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: DgText(
              'Gateway measurements and agent status',
              style: TextStyle(
                color: Color(0xFF202F68),
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const Divider(height: 1),
          Scrollbar(
            controller: _scrollController,
            thumbVisibility: true,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              controller: _scrollController,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 1600),
                child: DataTable(
                  headingRowHeight: 54,
                  dataRowMinHeight: 56,
                  dataRowMaxHeight: 68,
                  horizontalMargin: 24,
                  columnSpacing: 28,
                  columns: const [
                    DataColumn(label: DgText('Gateway')),
                    DataColumn(label: DgText('Quality status')),
                    DataColumn(label: DgText('Latency')),
                    DataColumn(label: DgText('Packet loss')),
                    DataColumn(label: DgText('Jitter')),
                    DataColumn(label: DgText('Agent status')),
                    DataColumn(label: DgText('Capacity')),
                    DataColumn(label: DgText('Active tunnels')),
                    DataColumn(label: DgText('CPU')),
                    DataColumn(label: DgText('Memory')),
                    DataColumn(label: DgText('Inbound')),
                    DataColumn(label: DgText('Outbound')),
                    DataColumn(label: DgText('Quality observed')),
                    DataColumn(label: DgText('Agent observed')),
                  ],
                  rows: [
                    for (final entry in rows)
                      DataRow(
                        cells: [
                          DataCell(DgText(entry.displayName)),
                          DataCell(
                            DgText(
                              entry.isRankable()
                                  ? 'Eligible'
                                  : entry.isHealthFresh()
                                      ? 'Limited'
                                      : 'No fresh data',
                            ),
                          ),
                          DataCell(
                            DgText(
                              entry.isHealthFresh()
                                  ? _number(entry.latencyMs, ' ms')
                                  : '—',
                            ),
                          ),
                          DataCell(
                            DgText(
                              entry.isHealthFresh()
                                  ? _number(entry.packetLossPercent, '%', decimals: 2)
                                  : '—',
                            ),
                          ),
                          DataCell(
                            DgText(
                              entry.isHealthFresh()
                                  ? _number(entry.jitterMs, ' ms')
                                  : '—',
                            ),
                          ),
                          DataCell(
                            DgText(
                              entry.isAgentHealthFresh()
                                  ? 'Fresh'
                                  : entry.agentObservedAt != null
                                      ? 'Stale'
                                      : 'No heartbeat',
                            ),
                          ),
                          DataCell(DgText(entry.isAgentHealthFresh() ? entry.capacityState ?? '—' : '—')),
                          DataCell(DgText(entry.isAgentHealthFresh() ? '${entry.activeTunnelCount ?? '—'}' : '—')),
                          DataCell(DgText(entry.isAgentHealthFresh() ? _number(entry.cpuPercent, '%') : '—')),
                          DataCell(DgText(entry.isAgentHealthFresh() ? _number(entry.memoryPercent, '%') : '—')),
                          DataCell(DgText(entry.isAgentHealthFresh() ? _number(entry.inboundMbps, ' Mbps') : '—')),
                          DataCell(DgText(entry.isAgentHealthFresh() ? _number(entry.outboundMbps, ' Mbps') : '—')),
                          DataCell(DgText(_timestamp(entry.healthObservedAt))),
                          DataCell(DgText(_timestamp(entry.agentObservedAt))),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DiagnosticNotice extends StatelessWidget {
  const _DiagnosticNotice({
    required this.title,
    required this.message,
    this.isError = false,
  });
  final String title;
  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isError ? const Color(0xFFFFF4F3) : Colors.white,
          border: Border.all(
            color: isError
                ? const Color(0xFFF5D4D1)
                : const Color(0xFFDFE9F5),
          ),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DgText(
              title,
              style: TextStyle(
                color: isError
                    ? const Color(0xFF9C4540)
                    : const Color(0xFF202F68),
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Gap(6),
            DgText(
              message,
              style: TextStyle(
                color: isError
                    ? const Color(0xFF9C4540)
                    : const Color(0xFF7889A8),
                fontSize: 10,
                height: 1.5,
              ),
            ),
          ],
        ),
      );
}

class _BrowserLimitationsNote extends StatelessWidget {
  const _BrowserLimitationsNote({
    required this.refreshedAt,
    required this.nativeProbeAvailable,
  });
  final DateTime refreshedAt;
  final bool nativeProbeAvailable;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8EA),
          border: Border.all(color: const Color(0xFFF2E0BC)),
          borderRadius: BorderRadius.circular(11),
        ),
        child: DgText(
          nativeProbeAvailable
              ? 'Gateway data is a separate server-agent feed, last refreshed at ${refreshedAt.toLocal()}. Device tests are foreground-only and measure the current operating-system route; they do not continuously monitor your network or directly measure the gateway.'
              : 'This browser session can view published gateway observations, last refreshed at ${refreshedAt.toLocal()}. Native DNS/TCP/UDP probes, public-egress lookup and tunnel counters require an installed native DēGlitch client.',
          style: const TextStyle(
            color: Color(0xFF88652B),
            fontSize: 10,
            height: 1.5,
          ),
        ),
      );
}
