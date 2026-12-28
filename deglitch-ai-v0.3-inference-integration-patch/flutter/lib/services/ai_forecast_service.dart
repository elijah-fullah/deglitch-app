import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Values must be genuine measurements from one observation window.
/// Do not substitute HTTPS latency for gateway RTT or invent packet counts.
class AiForecastFeatures {
  const AiForecastFeatures({
    this.gatewayRttMeanMs,
    this.gatewayRttP95Ms,
    this.gatewayPacketLossPct,
    this.gatewayMeanAbsSuccessiveRttDeltaMs,
    this.dnsRttMeanMs,
    this.dnsSuccessRate,
    this.tcpConnectSuccessNumeric,
    this.tcpConnectMs,
    this.httpsStatusCodeNumeric,
    this.httpsTotalMs,
    this.interfaceRxBytesDelta,
    this.interfaceTxBytesDelta,
    this.interfaceRxPacketsDelta,
    this.interfaceTxPacketsDelta,
  });

  final double? gatewayRttMeanMs;
  final double? gatewayRttP95Ms;
  final double? gatewayPacketLossPct;
  final double? gatewayMeanAbsSuccessiveRttDeltaMs;
  final double? dnsRttMeanMs;
  final double? dnsSuccessRate;
  final double? tcpConnectSuccessNumeric;
  final double? tcpConnectMs;
  final double? httpsStatusCodeNumeric;
  final double? httpsTotalMs;
  final double? interfaceRxBytesDelta;
  final double? interfaceTxBytesDelta;
  final double? interfaceRxPacketsDelta;
  final double? interfaceTxPacketsDelta;

  Map<String, Object?> toJson() => {
        'feature_gateway_rtt_mean_ms': gatewayRttMeanMs,
        'feature_gateway_rtt_p95_ms': gatewayRttP95Ms,
        'feature_gateway_packet_loss_pct': gatewayPacketLossPct,
        'feature_gateway_mean_abs_successive_rtt_delta_ms':
            gatewayMeanAbsSuccessiveRttDeltaMs,
        'feature_dns_rtt_mean_ms': dnsRttMeanMs,
        'feature_dns_success_rate': dnsSuccessRate,
        'feature_tcp_connect_success_numeric': tcpConnectSuccessNumeric,
        'feature_tcp_connect_ms': tcpConnectMs,
        'feature_https_status_code_numeric': httpsStatusCodeNumeric,
        'feature_https_total_ms': httpsTotalMs,
        'feature_interface_rx_bytes_delta': interfaceRxBytesDelta,
        'feature_interface_tx_bytes_delta': interfaceTxBytesDelta,
        'feature_interface_rx_packets_delta': interfaceRxPacketsDelta,
        'feature_interface_tx_packets_delta': interfaceTxPacketsDelta,
      };

  int get providedFeatureCount =>
      toJson().values.where((value) => value != null).length;
}

class AiForecastResult {
  const AiForecastResult({
    required this.nextGatewayRttMeanMs,
    required this.nextGatewayPacketLossPct,
    required this.providedFeatureCount,
    required this.requiredFeatureCount,
    required this.productionApproved,
    required this.warnings,
    this.serverTimeUtc,
  });

  final double nextGatewayRttMeanMs;
  final double nextGatewayPacketLossPct;
  final int providedFeatureCount;
  final int requiredFeatureCount;
  final bool productionApproved;
  final List<String> warnings;
  final DateTime? serverTimeUtc;

  factory AiForecastResult.fromJson(Map<String, dynamic> json) {
    final predictions = json['predictions'] as Map<String, dynamic>;
    final coverage = json['input_coverage'] as Map<String, dynamic>;

    return AiForecastResult(
      nextGatewayRttMeanMs:
          (predictions['next_gateway_rtt_mean_ms'] as num).toDouble(),
      nextGatewayPacketLossPct:
          (predictions['next_gateway_packet_loss_pct'] as num).toDouble(),
      providedFeatureCount:
          (coverage['provided_feature_count'] as num).toInt(),
      requiredFeatureCount:
          (coverage['required_feature_count'] as num).toInt(),
      productionApproved: json['production_approved'] == true,
      warnings: (json['warnings'] as List<dynamic>? ?? const [])
          .map((item) => item.toString())
          .toList(growable: false),
      serverTimeUtc: json['server_time_utc'] == null
          ? null
          : DateTime.tryParse(json['server_time_utc'].toString()),
    );
  }
}

class AiForecastException implements Exception {
  const AiForecastException(this.message);

  final String message;

  @override
  String toString() => 'AiForecastException: $message';
}

/// HTTP client for the DēGlitch experimental forecasting API.
///
/// Pass a LAN/development API URL when testing. Do not put a permanent secret
/// API key in a production mobile application; use authenticated user sessions
/// and server-side authorization for production.
class AiForecastService {
  AiForecastService({
    required this.baseUri,
    required this.apiKey,
    HttpClient? httpClient,
  }) : _httpClient = httpClient ?? HttpClient();

  final Uri baseUri;
  final String apiKey;
  final HttpClient _httpClient;

  Uri get _healthUri => baseUri.resolve('/health');
  Uri get _forecastUri => baseUri.resolve('/v1/forecast/next-window');

  Future<bool> checkHealth() async {
    final response = await _send(
      method: 'GET',
      uri: _healthUri,
      includeApiKey: false,
    );
    return response['status'] == 'ready' && response['models_loaded'] == true;
  }

  Future<AiForecastResult> predictNextWindow({
    required AiForecastFeatures features,
    String? profileId,
    DateTime? observedWindowEndUtc,
  }) async {
    if (features.providedFeatureCount == 0) {
      throw const AiForecastException(
        'No measured telemetry was supplied. A forecast was not requested.',
      );
    }

    final payload = <String, Object?>{
      'features': features.toJson(),
      'profile_id': profileId,
      'observed_window_end_utc':
          observedWindowEndUtc?.toUtc().toIso8601String(),
    };

    final response = await _send(
      method: 'POST',
      uri: _forecastUri,
      body: payload,
    );
    return AiForecastResult.fromJson(response);
  }

  Future<Map<String, dynamic>> _send({
    required String method,
    required Uri uri,
    Map<String, Object?>? body,
    bool includeApiKey = true,
  }) async {
    if (includeApiKey && apiKey.trim().isEmpty) {
      throw const AiForecastException(
        'The development API key has not been configured.',
      );
    }

    try {
      final request = await _httpClient.openUrl(method, uri).timeout(
            const Duration(seconds: 8),
          );
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');

      if (includeApiKey) {
        request.headers.set('X-API-Key', apiKey);
      }
      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.add(utf8.encode(jsonEncode(body)));
      }

      final response = await request.close().timeout(
            const Duration(seconds: 12),
          );
      final responseText = await utf8.decoder.bind(response).join().timeout(
            const Duration(seconds: 12),
          );

      Map<String, dynamic> decoded;
      try {
        decoded = jsonDecode(responseText) as Map<String, dynamic>;
      } on FormatException {
        throw AiForecastException(
          'The forecast API returned invalid JSON (HTTP ${response.statusCode}).',
        );
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final detail = decoded['detail']?.toString() ??
            'HTTP ${response.statusCode}';
        throw AiForecastException(detail);
      }
      return decoded;
    } on SocketException catch (error) {
      throw AiForecastException('Could not reach the forecast API: $error');
    } on TimeoutException {
      throw const AiForecastException('The forecast API request timed out.');
    } on HttpException catch (error) {
      throw AiForecastException('HTTP request failed: $error');
    }
  }

  void close() {
    _httpClient.close(force: true);
  }
}
