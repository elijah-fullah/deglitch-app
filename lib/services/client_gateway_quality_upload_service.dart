import 'dart:convert';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../model/de_glitch_server.dart';
import 'gateway_quality_measurement.dart';
import 'security_privacy_settings_service.dart';

class ClientGatewayQualityUploadResult {
  const ClientGatewayQualityUploadResult({
    required this.uploadedCount,
    this.skippedReason,
  });

  final int uploadedCount;
  final String? skippedReason;

  bool get uploaded => uploadedCount > 0;
}

/// Uploads minimized client-to-gateway measurement summaries after the user
/// has explicitly enabled sharing in Security & Privacy and presses Measure.
/// It never changes tunnel state and never sends raw samples or target IPs.
class ClientGatewayQualityUploadService {
  ClientGatewayQualityUploadService._();

  static final ClientGatewayQualityUploadService instance =
      ClientGatewayQualityUploadService._();

  static const String _baseUrl = String.fromEnvironment(
    'DEGLITCH_CLIENT_TELEMETRY_API_BASE_URL',
    defaultValue: 'https://deglitch-api.duckdns.org:8443',
  );
  static const String _consentVersion = 'client-quality-sharing-v1';
  static const Duration _requestTimeout = Duration(seconds: 15);

  final http.Client _client = http.Client();
  final Random _random = Random.secure();

  Future<ClientGatewayQualityUploadResult> uploadIfConsented(
    List<GatewayQualityMeasurement> measurements,
  ) async {
    if (measurements.isEmpty) {
      return const ClientGatewayQualityUploadResult(
        uploadedCount: 0,
        skippedReason: 'no_measurements',
      );
    }

    final privacy = await SecurityPrivacySettingsService.instance.loadLocal();
    if (!privacy.shareClientQualityTelemetry) {
      return const ClientGatewayQualityUploadResult(
        uploadedCount: 0,
        skippedReason: 'consent_disabled',
      );
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const ClientGatewayQualityUploadResult(
        uploadedCount: 0,
        skippedReason: 'signed_out',
      );
    }

    final platform = _platformName();
    if (platform == null) {
      return const ClientGatewayQualityUploadResult(
        uploadedCount: 0,
        skippedReason: 'unsupported_platform',
      );
    }

    final token = await user.getIdToken();
    if (token == null || token.isEmpty) {
      throw StateError('A Firebase sign-in token is unavailable.');
    }

    final valid = measurements
        .where(
          (m) =>
              DeGlitchServerCatalogue.byEndpointId(m.endpointId) != null &&
              m.responses >= 0 &&
              m.responses <= m.attempts &&
              m.attempts > 0,
        )
        .toList(growable: false);
    if (valid.isEmpty) {
      return const ClientGatewayQualityUploadResult(
        uploadedCount: 0,
        skippedReason: 'no_valid_measurements',
      );
    }

    final captureId = _uuidV4();
    final now = DateTime.now().toUtc();
    final payload = <String, Object?>{
      'schema_version': '1.0',
      'source': 'flutter_gateway_quality_probe',
      'data_class': 'real_observation',
      'consent_version': _consentVersion,
      'capture_id': captureId,
      'captured_at_utc': now.toIso8601String(),
      'client_platform': platform,
      'measurements': valid.map(_measurementPayload).toList(growable: false),
    };

    final base = _baseUrl.replaceFirst(RegExp(r'/+$'), '');
    final uri = Uri.parse('$base/v1/client-telemetry/gateway-quality');
    final response = await _client
        .post(
          uri,
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(payload),
        )
        .timeout(_requestTimeout);

    if (response.statusCode != 202) {
      // Do not include the response body, auth token, or account identity in logs.
      throw StateError(
        'Client telemetry service returned HTTP ${response.statusCode}.',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map || decoded['status'] != 'accepted') {
      throw StateError('Client telemetry service did not confirm acceptance.');
    }

    final accepted = decoded['accepted_count'];
    final acceptedCount = accepted is int ? accepted : valid.length;
    return ClientGatewayQualityUploadResult(
      uploadedCount: acceptedCount.clamp(0, valid.length).toInt(),
    );
  }

  Map<String, Object?> _measurementPayload(GatewayQualityMeasurement m) {
    final samples = m.rttSamplesMs.where((v) => v.isFinite && v >= 0).toList();
    final activeEndpointId = m.activeDglitchServerId == null
        ? null
        : (DeGlitchServerCatalogue.containsId(m.activeDglitchServerId!)
              ? DeGlitchServerCatalogue.byId(
                  m.activeDglitchServerId!,
                ).endpointId
              : null);
    final mean = samples.isEmpty
        ? null
        : samples.reduce((a, b) => a + b) / samples.length;

    return {
      'observation_id': _uuidV4(),
      'endpoint_id': m.endpointId,
      'gateway_id': m.gatewayId,
      'measurement_method_version': m.methodVersion,
      'observed_at_utc': m.completedAtUtc.toUtc().toIso8601String(),
      'window_start_utc': m.startedAtUtc.toUtc().toIso8601String(),
      'window_end_utc': m.completedAtUtc.toUtc().toIso8601String(),
      'probes_sent': m.attempts,
      'probes_received': m.responses,
      // Zero replies is unavailable, not a proven 100% loss rate.
      'probe_loss_pct': m.responses == 0 ? null : m.probeNonResponsePercent,
      'rtt_min_ms': samples.isEmpty
          ? null
          : samples.reduce((a, b) => a < b ? a : b),
      'rtt_mean_ms': mean,
      'rtt_median_ms': m.medianRttMs,
      'rtt_p95_ms': m.p95RttMs,
      'rtt_max_ms': samples.isEmpty
          ? null
          : samples.reduce((a, b) => a > b ? a : b),
      'rtt_variation_ms': m.rttVariationMs,
      'tunnel_active': m.measuredWhileDglitchTunnelActive,
      'active_endpoint_id': activeEndpointId,
    };
  }

  String? _platformName() {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'android';
      case TargetPlatform.iOS:
        return 'ios';
      case TargetPlatform.windows:
        return 'windows';
      case TargetPlatform.macOS:
        return 'macos';
      case TargetPlatform.linux:
        return 'linux';
      case TargetPlatform.fuchsia:
        return null;
    }
  }

  String _uuidV4() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }
}
