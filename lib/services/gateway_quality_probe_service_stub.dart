import 'dart:math';

import '../model/de_glitch_server.dart';
import 'gateway_quality_measurement.dart';

/// Browser-safe API surface for builds where dart:io is unavailable.
/// Native UDP probing is implemented by gateway_quality_probe_service_io.dart.
class GatewayQualityProbeService {
  GatewayQualityProbeService({
    this.port = defaultPort,
    this.sampleCount = 12,
    this.sampleTimeout = const Duration(milliseconds: 700),
    this.sampleInterval = const Duration(milliseconds: 100),
    Random? random,
  }) {
    if (port < 1 || port > 65535) {
      throw ArgumentError.value(port, 'port');
    }
    if (sampleCount < 4 || sampleCount > 30) {
      throw ArgumentError.value(sampleCount, 'sampleCount');
    }
  }

  static const int defaultPort = 51821;
  static const String methodVersion = 'gateway-udp-echo-v1.2';

  final int port;
  final int sampleCount;
  final Duration sampleTimeout;
  final Duration sampleInterval;

  Future<List<GatewayQualityMeasurement>> probeAll({
    bool persistHistory = true,
    bool measuredWhileDglitchTunnelActive = false,
    String? activeDglitchServerId,
    bool independentUnderlay = false,
  }) async => const [];

  Future<GatewayQualityMeasurement> probeServer(
    DeGlitchServer server, {
    bool measuredWhileDglitchTunnelActive = false,
    String? activeDglitchServerId,
    bool independentUnderlay = false,
  }) async {
    throw UnsupportedError(
      'Gateway UDP probes require a supported native DēGlitch client.',
    );
  }

  Future<void> recordMeasurement(GatewayQualityMeasurement measurement) async {}

  Future<List<GatewayQualityMeasurement>> loadLatest() async => const [];

  Future<List<GatewayQualityMeasurement>> loadLatestIndependent({
    DateTime? now,
    Duration maxAge = const Duration(minutes: 5),
  }) async => const [];

  Future<List<GatewayQualityMeasurement>> loadHistory(String endpointId) async => const [];
}
