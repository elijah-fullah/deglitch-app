import '../model/de_glitch_server.dart';

class GatewayQualityMeasurement {
  const GatewayQualityMeasurement({
    required this.endpointId,
    required this.gatewayId,
    required this.serverId,
    required this.serverName,
    required this.targetHost,
    required this.targetPort,
    required this.startedAtUtc,
    required this.completedAtUtc,
    required this.attempts,
    required this.responses,
    required this.rttSamplesMs,
    required this.methodVersion,
    this.error,
    this.measuredWhileDglitchTunnelActive = false,
    this.activeDglitchServerId,
    this.routeKind = 'unknown',
    this.interfaceName,
    this.probePlatform = 'unknown',
  });

  final String endpointId;
  final String gatewayId;
  final String serverId;
  final String serverName;
  final String targetHost;
  final int targetPort;
  final DateTime startedAtUtc;
  final DateTime completedAtUtc;
  final int attempts;
  final int responses;
  final List<double> rttSamplesMs;
  final String methodVersion;
  final String? error;

  /// True when the native DēGlitch tunnel was reported up during this window.
  /// OS routing can still vary by platform and route policy; this is context,
  /// not proof that every datagram traversed that tunnel.
  final bool measuredWhileDglitchTunnelActive;
  final String? activeDglitchServerId;

  /// Actual native route used by the probe: underlay, activeTunnel, or unknown.
  /// Only `underlay` observations can be used to rank a different gateway.
  final String routeKind;
  final String? interfaceName;
  final String probePlatform;

  bool get isIndependentUnderlay => routeKind == 'underlay';

  String get routeContextLabel => measuredWhileDglitchTunnelActive
      ? (activeDglitchServerId == null
            ? 'DēGlitch tunnel active; exact active profile unavailable'
            : 'DēGlitch tunnel active (${DeGlitchServerCatalogue.byId(activeDglitchServerId!).name}); probes may use that route')
      : 'No active DēGlitch tunnel was reported; probes may still use another VPN, proxy or OS route policy';

  /// Null means no reply was received; the responder may be unavailable or blocked.
  double? get probeNonResponsePercent => attempts <= 0 || responses <= 0
      ? null
      : ((attempts - responses) / attempts) * 100.0;

  double? get medianRttMs => _median(rttSamplesMs);
  double? get p95RttMs => _percentile(rttSamplesMs, 0.95);
  double? get rttVariationMs => _meanAbsoluteSuccessiveDelta(rttSamplesMs);

  bool get hasEnoughSamples => attempts >= 8 && responses >= 8;

  bool isFresh({DateTime? now, Duration maxAge = const Duration(minutes: 5)}) {
    final current = (now ?? DateTime.now().toUtc()).toUtc();
    final age = current.difference(completedAtUtc.toUtc());
    return !age.isNegative && age <= maxAge;
  }

  Map<String, Object?> toMap() => {
    'endpointId': endpointId,
    'gatewayId': gatewayId,
    'serverId': serverId,
    'serverName': serverName,
    'targetHost': targetHost,
    'targetPort': targetPort,
    'startedAtUtc': startedAtUtc.toIso8601String(),
    'completedAtUtc': completedAtUtc.toIso8601String(),
    'attempts': attempts,
    'responses': responses,
    'rttSamplesMs': rttSamplesMs,
    'methodVersion': methodVersion,
    'error': error,
    'measuredWhileDglitchTunnelActive': measuredWhileDglitchTunnelActive,
    'activeDglitchServerId': activeDglitchServerId,
    'routeKind': routeKind,
    'interfaceName': interfaceName,
    'probePlatform': probePlatform,
  };

  factory GatewayQualityMeasurement.fromMap(Map<String, dynamic> map) {
    final rawSamples = map['rttSamplesMs'];
    final samples = rawSamples is List
        ? rawSamples.whereType<num>().map((value) => value.toDouble()).toList()
        : <double>[];
    return GatewayQualityMeasurement(
      endpointId: map['endpointId'] as String,
      gatewayId: map['gatewayId'] as String,
      serverId: map['serverId'] as String,
      serverName: map['serverName'] as String,
      targetHost: map['targetHost'] as String,
      targetPort: map['targetPort'] as int,
      startedAtUtc: DateTime.parse(map['startedAtUtc'] as String).toUtc(),
      completedAtUtc: DateTime.parse(map['completedAtUtc'] as String).toUtc(),
      attempts: map['attempts'] as int,
      responses: map['responses'] as int,
      rttSamplesMs: List.unmodifiable(samples),
      methodVersion: map['methodVersion'] as String,
      error: map['error'] as String?,
      measuredWhileDglitchTunnelActive:
          map['measuredWhileDglitchTunnelActive'] == true,
      activeDglitchServerId: map['activeDglitchServerId'] as String?,
      routeKind: map['routeKind'] as String? ?? 'unknown',
      interfaceName: map['interfaceName'] as String?,
      probePlatform: map['probePlatform'] as String? ?? 'unknown',
    );
  }

  static double? _median(List<double> values) {
    if (values.isEmpty) return null;
    final sorted = [...values]..sort();
    final middle = sorted.length ~/ 2;
    if (sorted.length.isOdd) return sorted[middle];
    return (sorted[middle - 1] + sorted[middle]) / 2.0;
  }

  static double? _percentile(List<double> values, double percentile) {
    if (values.isEmpty) return null;
    final sorted = [...values]..sort();
    final index = (sorted.length * percentile).ceil() - 1;
    return sorted[index.clamp(0, sorted.length - 1).toInt()];
  }

  static double? _meanAbsoluteSuccessiveDelta(List<double> values) {
    if (values.length < 2) return null;
    var total = 0.0;
    for (var index = 1; index < values.length; index++) {
      total += (values[index] - values[index - 1]).abs();
    }
    return total / (values.length - 1);
  }
}

/// Foreground gateway-quality probes for native DēGlitch clients.
///
/// This service never changes VPN state. The target is each gateway's public IPv6 address on the dedicated UDP probe
/// port, with a verified public IPv4 fallback if IPv6 does not reply. If a full-tunnel VPN is
/// already active, the OS routing policy may send these probes through that
/// current tunnel; callers must preserve that route context in diagnostics.
