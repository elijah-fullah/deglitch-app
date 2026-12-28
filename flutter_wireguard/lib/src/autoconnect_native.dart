import 'package:flutter/services.dart';

/// A UDP echo observation collected on the network underneath the DēGlitch
/// tunnel. [routeKind] must be `underlay` before a sample is eligible for
/// cross-gateway ranking.
class UnderlayProbeResult {
  const UnderlayProbeResult({
    required this.host,
    required this.port,
    required this.attempts,
    required this.responses,
    required this.rttSamplesMs,
    required this.routeKind,
    required this.platform,
    this.interfaceName,
    this.error,
  });

  final String host;
  final int port;
  final int attempts;
  final int responses;
  final List<double> rttSamplesMs;
  final String routeKind;
  final String platform;
  final String? interfaceName;
  final String? error;

  bool get isIndependentUnderlay => routeKind == 'underlay';

  factory UnderlayProbeResult.fromMap(Map<Object?, Object?> map) {
    final rawSamples = map['rttSamplesMs'];
    return UnderlayProbeResult(
      host: map['host'] as String? ?? '',
      port: map['port'] as int? ?? 0,
      attempts: map['attempts'] as int? ?? 0,
      responses: map['responses'] as int? ?? 0,
      rttSamplesMs: rawSamples is List
          ? rawSamples.whereType<num>().map((e) => e.toDouble()).toList(growable: false)
          : const <double>[],
      routeKind: map['routeKind'] as String? ?? 'unknown',
      platform: map['platform'] as String? ?? 'unknown',
      interfaceName: map['interfaceName'] as String?,
      error: map['error'] as String?,
    );
  }
}

/// Native per-platform adapter for independent underlay probing.
///
/// This API intentionally has no Dart RawDatagramSocket fallback: a fallback
/// socket can be captured by the active full-tunnel VPN and then falsely
/// presented as an independent candidate measurement.
class DeGlitchNativeAutoConnect {
  DeGlitchNativeAutoConnect._();
  static final DeGlitchNativeAutoConnect instance = DeGlitchNativeAutoConnect._();

  static const MethodChannel _channel = MethodChannel('deglitch/autoconnect_native');
  static const Set<String> _allowedHosts = <String>{
    '143.198.198.246',
    '144.126.237.195',
    '167.71.92.239',
  };

  Future<Map<String, Object?>> capabilities() async {
    final value = await _channel.invokeMapMethod<Object?, Object?>('capabilities');
    return (value ?? const <Object?, Object?>{}).map(
      (key, value) => MapEntry(key.toString(), value as Object?),
    );
  }

  Future<UnderlayProbeResult> probeUnderlay({
    required String host,
    required int port,
    int samples = 10,
    int timeoutMs = 900,
  }) async {
    if (!_allowedHosts.contains(host)) {
      throw ArgumentError.value(host, 'host', 'Only published DēGlitch gateway IPs may be probed.');
    }
    if (port != 51821) throw ArgumentError.value(port, 'port', 'Only UDP 51821 is permitted.');
    if (samples < 3 || samples > 20) throw ArgumentError.value(samples, 'samples');
    if (timeoutMs < 100 || timeoutMs > 3000) {
      throw ArgumentError.value(timeoutMs, 'timeoutMs');
    }
    final map = await _channel.invokeMapMethod<Object?, Object?>(
      'probeUnderlay',
      <String, Object>{
        'host': host,
        'port': port,
        'samples': samples,
        'timeoutMs': timeoutMs,
      },
    );
    if (map == null) throw PlatformException(
      code: 'empty_underlay_result',
      message: 'Native underlay probe returned no result.',
    );
    return UnderlayProbeResult.fromMap(map);
  }
  /// Sends the validated local profiles to a native long-lived supervisor.
  /// Native implementations must store private profile text only in the OS
  /// protected store; they must never log or send it to the control plane.
  Future<String?> activeGatewayId() async {
    return _channel.invokeMethod<String>('activeGatewayId');
  }

  Future<void> setActiveGatewayId(String gatewayId) async {
    await _channel.invokeMethod<void>(
      'setActiveGatewayId',
      <String, Object>{'gatewayId': gatewayId},
    );
  }

  Future<Map<String, Object?>> configureAutoConnect({
    required bool enabled,
    required List<Map<String, String>> profiles,
    String? activeGatewayId,
    String activity = 'general',
    bool preferLowLatency = true,
    bool preferStability = true,
  }) async {
    final value = await _channel.invokeMapMethod<Object?, Object?>(
      'configureAutoConnect',
      <String, Object?>{
        'enabled': enabled,
        'profiles': profiles,
        if (activeGatewayId != null) 'activeGatewayId': activeGatewayId,
        'activity': activity,
        'preferLowLatency': preferLowLatency,
        'preferStability': preferStability,
        'minimumImprovementRatio': 0.20,
        'requiredConsecutiveAssessments': 2,
        'minimumDwellSeconds': 600,
        'assessmentIntervalSeconds': 180,
      },
    );
    return (value ?? const <Object?, Object?>{}).map(
      (key, value) => MapEntry(key.toString(), value as Object?),
    );
  }

}
