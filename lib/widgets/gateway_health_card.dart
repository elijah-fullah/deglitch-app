import 'package:flutter/material.dart';

import '../services/dg_ui_text.dart';
import '../services/gateway_catalogue_service.dart';
import '../services/gateway_quality_probe_service.dart';

/// Shows trusted server-side agent observations and the latest local
/// device-to-gateway probe for one selected gateway. It never starts probes.
class GatewayHealthCard extends StatefulWidget {
  const GatewayHealthCard({
    super.key,
    required this.endpointId,
    this.compact = false,
    this.onTap,
  });

  final String endpointId;
  final bool compact;
  final VoidCallback? onTap;

  @override
  State<GatewayHealthCard> createState() => _GatewayHealthCardState();
}

class _GatewayHealthCardState extends State<GatewayHealthCard> {
  late final Stream<GatewayCatalogueSnapshot> _catalogueStream;
  late final Future<List<GatewayQualityMeasurement>> _qualityFuture;

  @override
  void initState() {
    super.initState();
    _catalogueStream = GatewayCatalogueService().watchPublished();
    _qualityFuture = GatewayQualityProbeService().loadLatest();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<GatewayCatalogueSnapshot>(
      stream: _catalogueStream,
      builder: (context, catalogueSnapshot) {
        GatewayCatalogueEntry? entry;
        for (final candidate in catalogueSnapshot.data?.endpoints ?? <GatewayCatalogueEntry>[]) {
          if (candidate.endpointId == widget.endpointId) {
            entry = candidate;
            break;
          }
        }

        if (catalogueSnapshot.hasError) {
          return _card(
            title: 'Gateway health',
            status: 'Unavailable',
            statusColor: const Color(0xFF8395A7),
            children: const [
              'Live server observations could not be loaded.',
            ],
          );
        }
        if (entry == null) {
          return _card(
            title: 'Gateway health',
            status: catalogueSnapshot.connectionState == ConnectionState.waiting
                ? 'Loading'
                : 'Not published',
            statusColor: const Color(0xFF8395A7),
            children: const [
              'No matching published gateway record is available.',
            ],
          );
        }

        final now = DateTime.now().toUtc();
        final fresh = entry.isAgentHealthFresh(now: now);
        final operational = fresh && entry.operationalStatus == 'online';
        final status = operational
            ? 'Online'
            : entry.operationalStatus == 'offline'
                ? 'Offline'
                : fresh
                    ? entry.operationalStatus
                    : 'Stale heartbeat';
        final statusColor = operational
            ? const Color(0xFF0B9A68)
            : entry.operationalStatus == 'offline'
                ? const Color(0xFFD34D4D)
                : const Color(0xFFB37B20);

        return FutureBuilder<List<GatewayQualityMeasurement>>(
          future: _qualityFuture,
          builder: (context, qualitySnapshot) {
            GatewayQualityMeasurement? measurement;
            for (final item in qualitySnapshot.data ?? <GatewayQualityMeasurement>[]) {
              if (item.endpointId == widget.endpointId) {
                measurement = item;
                break;
              }
            }
            final qualityFresh = measurement?.isFresh(now: now) == true;
            final qualityReady = qualityFresh &&
                measurement!.hasEnoughSamples &&
                measurement.medianRttMs != null;

            final children = <String>[
              if (fresh) ...[
                'CPU ${_percent(entry?.cpuPercent)}',
                'Memory ${_percent(entry?.memoryPercent)}',
                'Recent peer handshakes ${entry?.activeTunnelCount ?? 'unavailable'}',
                if (entry?.inboundMbps != null || entry?.outboundMbps != null)
                  'Gateway interface sample: RX ${_mbps(entry?.inboundMbps)} · TX ${_mbps(entry?.outboundMbps)}',
                if (entry?.agentObservedAt != null)
                  'Agent ${entry?.agentVersion ?? 'unknown'} · ${entry?.agentObservedAt!.toIso8601String()}',
              ] else ...[
                'Gateway CPU, memory and peer observations are not fresh.',
                if (entry?.agentObservedAt != null)
                  'Last agent observation: ${entry?.agentObservedAt!.toIso8601String()}',
              ],
              if (qualityReady) ...[
                'This device → gateway: median RTT ${measurement.medianRttMs!.toStringAsFixed(1)} ms · P95 ${measurement.p95RttMs!.toStringAsFixed(1)} ms',
                'UDP probe non-response ${measurement.probeNonResponsePercent!.toStringAsFixed(1)}% · ${measurement.responses}/${measurement.attempts} replies',
                'Probe ${measurement.methodVersion} · ${measurement.completedAtUtc.toIso8601String()}',
              ] else
                'No fresh device-to-gateway probe result. Run Diagnostics to measure this path.',
              if (!widget.compact)
                'Interface RX/TX values are short gateway counter samples, not a maximum-speed test. Peer count means handshakes seen in the agent lookback window.',
            ];

            return _card(
              title: 'Gateway health · ${entry?.displayName}',
              status: status,
              statusColor: statusColor,
              children: children,
            );
          },
        );
      },
    );
  }

  Widget _card({
    required String title,
    required String status,
    required Color statusColor,
    required List<String> children,
  }) {
    final content = Container(
      width: double.infinity,
      padding: EdgeInsets.all(widget.compact ? 12 : 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFDCEBFA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: DgText(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF12447F),
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: DgText(
                  status,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final child in children) ...[
            DgText(
              child,
              maxLines: widget.compact ? 2 : 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF607D9A),
                fontSize: 9.5,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 3),
          ],
        ],
      ),
    );

    if (widget.onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(15),
        child: content,
      ),
    );
  }

  String _percent(double? value) =>
      value == null ? 'unavailable' : '${value.toStringAsFixed(1)}%';

  String _mbps(double? value) =>
      value == null ? 'unavailable' : '${value.toStringAsFixed(3)} Mbps';
}
