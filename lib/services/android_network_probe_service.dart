import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import 'ai_forecast_service.dart';

/// Collects genuine, foreground network measurements on native Dart IO platforms.
///
/// DNS, TCP and HTTPS checks are measured independently. Public STUN probes
/// and bounded Cloudflare transfers are implemented by
/// [ActivityAwareDiagnosticsService]. These are measurements of the current
/// operating-system network path, not proof of performance to one particular
/// DēGlitch gateway.
///
/// This service never connects, disconnects, or switches VPN profiles. Its
/// legacy class name is retained so existing Android/mobile callers remain
/// source-compatible.
class AndroidNetworkProbeService {
  AndroidNetworkProbeService({
    this.dnsServer = '1.1.1.1',
    this.dnsQueryName = 'example.com',
    this.dnsCount = 5,
    this.tcpHost = '1.1.1.1',
    this.tcpPort = 443,
    this.httpsHost = 'www.gstatic.com',
    this.httpsPath = '/generate_204',
    this.timeout = const Duration(seconds: 5),
  }) {
    if (dnsCount < 1 || dnsCount > 20) {
      throw ArgumentError.value(dnsCount, 'dnsCount');
    }

    if (tcpPort < 1 || tcpPort > 65535) {
      throw ArgumentError.value(tcpPort, 'tcpPort');
    }
  }

  final String dnsServer;
  final String dnsQueryName;
  final int dnsCount;

  final String tcpHost;
  final int tcpPort;

  final String httpsHost;
  final String httpsPath;

  final Duration timeout;

  static const String measurementMethodVersion = 'device-network-probes-0.2.0';

  static const String _userAgent = 'DGlitch-Live-Telemetry/0.1';

  final Random _random = Random.secure();

  /// Checks the public egress addresses used by this Flutter application.
  ///
  /// This is a diagnostic only. These addresses are never submitted
  /// as forecasting model features.
  Future<AndroidPublicEgressCheck> checkPublicEgress() async {
    if (kIsWeb || !const {TargetPlatform.android, TargetPlatform.iOS, TargetPlatform.windows, TargetPlatform.macOS, TargetPlatform.linux}.contains(defaultTargetPlatform)) {
      throw UnsupportedError(
        'Native network diagnostics require a supported native DēGlitch app.',
      );
    }

    final results = await Future.wait<_PublicAddressProbe>([
      _readPublicAddress(
        Uri.https('api.ipify.org', '/'),
        InternetAddressType.IPv4,
      ),
      _readPublicAddress(
        Uri.https('api6.ipify.org', '/'),
        InternetAddressType.IPv6,
      ),
    ]);

    return AndroidPublicEgressCheck(
      checkedAtUtc: DateTime.now().toUtc(),
      ipv4: results[0].address,
      ipv4LatencyMs: results[0].latencyMs,
      ipv4Error: results[0].error,
      ipv6: results[1].address,
      ipv6LatencyMs: results[1].latencyMs,
      ipv6Error: results[1].error,
    );
  }

  Future<_PublicAddressProbe> _readPublicAddress(
    Uri uri,
    InternetAddressType expectedType,
  ) async {
    final client = HttpClient()..connectionTimeout = timeout;

    final stopwatch = Stopwatch()..start();

    try {
      final request = await client.getUrl(uri).timeout(timeout);

      request.headers.set(HttpHeaders.acceptHeader, 'text/plain');
      request.headers.set(HttpHeaders.userAgentHeader, _userAgent);

      final response = await request.close().timeout(timeout);

      final body = await utf8.decoder.bind(response).join().timeout(timeout);

      stopwatch.stop();

      if (response.statusCode != HttpStatus.ok) {
        return _PublicAddressProbe(
          error: 'HTTP ${response.statusCode}',
          latencyMs: stopwatch.elapsedMicroseconds / 1000.0,
        );
      }

      final address = InternetAddress.tryParse(body.trim());

      if (address == null || address.type != expectedType) {
        return _PublicAddressProbe(
          error: 'The endpoint returned an invalid address family.',
          latencyMs: stopwatch.elapsedMicroseconds / 1000.0,
        );
      }

      return _PublicAddressProbe(
        address: address.address,
        latencyMs: stopwatch.elapsedMicroseconds / 1000.0,
      );
    } on SocketException {
      return const _PublicAddressProbe(error: 'Network socket error.');
    } on HandshakeException {
      return const _PublicAddressProbe(error: 'TLS handshake failed.');
    } on TimeoutException {
      return const _PublicAddressProbe(error: 'Request timed out.');
    } on HttpException {
      return const _PublicAddressProbe(error: 'HTTP request failed.');
    } finally {
      stopwatch.stop();
      client.close(force: true);
    }
  }

  /// Runs one real observation window.
  ///
  /// DNS, TCP and HTTPS are measured independently.
  /// No synthetic values are inserted for unavailable measurements.
  Future<AndroidNetworkProbeWindow> collectWindow() async {
    if (kIsWeb || !const {TargetPlatform.android, TargetPlatform.iOS, TargetPlatform.windows, TargetPlatform.macOS, TargetPlatform.linux}.contains(defaultTargetPlatform)) {
      throw UnsupportedError(
        'Native network diagnostics require a supported native DēGlitch app.',
      );
    }

    final startedAtUtc = DateTime.now().toUtc();

    // ---------------------------------------------------------------
    // 1. DNS probes
    // ---------------------------------------------------------------

    final successfulDnsRtts = <double>[];
    var dnsSuccesses = 0;

    for (var i = 0; i < dnsCount; i++) {
      final result = await _probeDns();

      if (result.success && result.durationMs != null) {
        dnsSuccesses++;
        successfulDnsRtts.add(result.durationMs!);
      }
    }

    final dnsMeanMs = successfulDnsRtts.isEmpty
        ? null
        : successfulDnsRtts.reduce((a, b) => a + b) / successfulDnsRtts.length;

    final dnsSuccessRate = dnsSuccesses / dnsCount;

    // ---------------------------------------------------------------
    // 2. TCP connection probe
    // ---------------------------------------------------------------

    final tcpResult = await _probeTcp();

    // ---------------------------------------------------------------
    // 3. HTTPS probe
    // ---------------------------------------------------------------

    final httpsResult = await _probeHttps();

    final completedAtUtc = DateTime.now().toUtc();

    final warnings = <String>[];

    if (dnsSuccesses < dnsCount) {
      warnings.add('DNS: $dnsSuccesses/$dnsCount queries succeeded.');
    }

    if (!tcpResult.success) {
      warnings.add('TCP connection probe failed.');
    }

    if (httpsResult.statusCode == null) {
      warnings.add('HTTPS response could not be measured.');
    } else if (httpsResult.statusCode != 204) {
      warnings.add(
        'HTTPS returned HTTP ${httpsResult.statusCode}, not HTTP 204.',
      );
    }

    if (startedAtUtc.isAfter(completedAtUtc)) {
      warnings.add('Invalid observation timestamps.');
    }

    final features = AiForecastFeatures(
      // Gateway measurements remain unavailable.
      gatewayRttMeanMs: null,
      gatewayRttP95Ms: null,
      gatewayPacketLossPct: null,
      gatewayMeanAbsSuccessiveRttDeltaMs: null,

      // Genuine DNS measurements.
      dnsRttMeanMs: dnsMeanMs,
      dnsSuccessRate: dnsSuccessRate,

      // Genuine TCP measurements.
      tcpConnectSuccessNumeric: tcpResult.success ? 1.0 : 0.0,
      tcpConnectMs: tcpResult.durationMs,

      // Genuine HTTPS measurements.
      httpsStatusCodeNumeric: httpsResult.statusCode?.toDouble(),
      httpsTotalMs: httpsResult.durationMs,

      // Interface byte counters are read separately from the native tunnel adapter.
      interfaceRxBytesDelta: null,
      interfaceTxBytesDelta: null,
      interfaceRxPacketsDelta: null,
      interfaceTxPacketsDelta: null,
    );

    return AndroidNetworkProbeWindow(
      startedAtUtc: startedAtUtc,
      completedAtUtc: completedAtUtc,
      features: features,
      dnsQueriesSent: dnsCount,
      dnsQueriesSucceeded: dnsSuccesses,
      tcpConnected: tcpResult.success,
      tcpConnectMs: tcpResult.durationMs,
      httpsStatusCode: httpsResult.statusCode,
      httpsTotalMs: httpsResult.durationMs,
      warnings: List.unmodifiable(warnings),
    );
  }

  // -----------------------------------------------------------------
  // DNS: UDP A-record query, matching the Windows collector's method.
  // -----------------------------------------------------------------

  Future<_DnsProbeResult> _probeDns() async {
    final transactionId = _random.nextInt(65536);

    late final Uint8List query;

    try {
      query = _buildDnsQuery(dnsQueryName, transactionId);
    } on FormatException {
      return const _DnsProbeResult(success: false, durationMs: null);
    }

    RawDatagramSocket socket;

    try {
      socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    } on SocketException {
      return const _DnsProbeResult(success: false, durationMs: null);
    }

    final completer = Completer<_DnsProbeResult>();
    final stopwatch = Stopwatch();

    final subscription = socket.listen(
      (event) {
        if (event != RawSocketEvent.read) return;

        final datagram = socket.receive();
        if (datagram == null || completer.isCompleted) return;

        final response = datagram.data;
        final elapsedMs = stopwatch.elapsedMicroseconds / 1000.0;

        if (response.length < 12) {
          completer.complete(
            _DnsProbeResult(success: false, durationMs: elapsedMs),
          );
          return;
        }

        final data = ByteData.sublistView(response);
        final responseId = data.getUint16(0);
        final flags = data.getUint16(2);

        final correctId = responseId == transactionId;
        final isResponse = (flags & 0x8000) != 0;

        if (!correctId || !isResponse) {
          completer.complete(
            _DnsProbeResult(success: false, durationMs: elapsedMs),
          );
          return;
        }

        final responseCode = flags & 0x000F;

        completer.complete(
          _DnsProbeResult(success: responseCode == 0, durationMs: elapsedMs),
        );
      },
      onError: (Object error) {
        if (!completer.isCompleted) {
          completer.complete(
            const _DnsProbeResult(success: false, durationMs: null),
          );
        }
      },
    );

    try {
      stopwatch.start();

      socket.send(query, InternetAddress(dnsServer), 53);

      return await completer.future.timeout(
        timeout,
        onTimeout: () =>
            const _DnsProbeResult(success: false, durationMs: null),
      );
    } on SocketException {
      return const _DnsProbeResult(success: false, durationMs: null);
    } finally {
      stopwatch.stop();
      await subscription.cancel();
      socket.close();
    }
  }

  Uint8List _buildDnsQuery(String name, int transactionId) {
    final labels = name.split('.');

    if (labels.isEmpty || labels.any((label) => label.isEmpty)) {
      throw const FormatException('Invalid DNS query name.');
    }

    final qname = <int>[];

    for (final label in labels) {
      final bytes = ascii.encode(label);

      if (bytes.isEmpty ||
          bytes.length > 63 ||
          bytes.any((byte) => byte > 127)) {
        throw const FormatException(
          'DNS labels must contain valid ASCII characters.',
        );
      }

      qname.add(bytes.length);
      qname.addAll(bytes);
    }

    qname.add(0);

    // QTYPE=A, QCLASS=IN.
    qname.addAll([0, 1, 0, 1]);

    final header = ByteData(12)
      ..setUint16(0, transactionId)
      ..setUint16(2, 0x0100)
      ..setUint16(4, 1)
      ..setUint16(6, 0)
      ..setUint16(8, 0)
      ..setUint16(10, 0);

    return Uint8List.fromList([...header.buffer.asUint8List(), ...qname]);
  }

  // -----------------------------------------------------------------
  // TCP: timed connection to 1.1.1.1:443.
  // -----------------------------------------------------------------

  Future<_TcpProbeResult> _probeTcp() async {
    final stopwatch = Stopwatch()..start();
    Socket? socket;

    try {
      socket = await Socket.connect(tcpHost, tcpPort, timeout: timeout);

      stopwatch.stop();

      return _TcpProbeResult(
        success: true,
        durationMs: stopwatch.elapsedMicroseconds / 1000.0,
      );
    } on SocketException {
      return const _TcpProbeResult(success: false, durationMs: null);
    } on TimeoutException {
      return const _TcpProbeResult(success: false, durationMs: null);
    } finally {
      socket?.destroy();
      stopwatch.stop();
    }
  }

  // -----------------------------------------------------------------
  // HTTPS: timed GET to the same 204 endpoint as Windows.
  // -----------------------------------------------------------------

  Future<_HttpsProbeResult> _probeHttps() async {
    final client = HttpClient()
      ..connectionTimeout = timeout
      ..idleTimeout = timeout;

    final stopwatch = Stopwatch()..start();

    try {
      final uri = Uri(scheme: 'https', host: httpsHost, path: httpsPath);

      final request = await client.getUrl(uri).timeout(timeout);

      request.headers.set(HttpHeaders.userAgentHeader, _userAgent);

      final response = await request.close().timeout(timeout);

      stopwatch.stop();

      return _HttpsProbeResult(
        statusCode: response.statusCode,
        durationMs: stopwatch.elapsedMicroseconds / 1000.0,
      );
    } on SocketException {
      return const _HttpsProbeResult(statusCode: null, durationMs: null);
    } on HttpException {
      return const _HttpsProbeResult(statusCode: null, durationMs: null);
    } on HandshakeException {
      return const _HttpsProbeResult(statusCode: null, durationMs: null);
    } on TimeoutException {
      return const _HttpsProbeResult(statusCode: null, durationMs: null);
    } finally {
      stopwatch.stop();
      client.close(force: true);
    }
  }
}

class AndroidNetworkProbeWindow {
  const AndroidNetworkProbeWindow({
    required this.startedAtUtc,
    required this.completedAtUtc,
    required this.features,
    required this.dnsQueriesSent,
    required this.dnsQueriesSucceeded,
    required this.tcpConnected,
    required this.tcpConnectMs,
    required this.httpsStatusCode,
    required this.httpsTotalMs,
    required this.warnings,
  });

  final DateTime startedAtUtc;
  final DateTime completedAtUtc;

  final AiForecastFeatures features;

  final int dnsQueriesSent;
  final int dnsQueriesSucceeded;

  final bool tcpConnected;
  final double? tcpConnectMs;

  final int? httpsStatusCode;
  final double? httpsTotalMs;

  final List<String> warnings;

  int get providedFeatureCount => features.providedFeatureCount;
}

class _DnsProbeResult {
  const _DnsProbeResult({required this.success, required this.durationMs});

  final bool success;
  final double? durationMs;
}

class _TcpProbeResult {
  const _TcpProbeResult({required this.success, required this.durationMs});

  final bool success;
  final double? durationMs;
}

class _HttpsProbeResult {
  const _HttpsProbeResult({required this.statusCode, required this.durationMs});

  final int? statusCode;
  final double? durationMs;
}

class AndroidPublicEgressCheck {
  const AndroidPublicEgressCheck({
    required this.checkedAtUtc,
    this.ipv4,
    this.ipv4LatencyMs,
    this.ipv4Error,
    this.ipv6,
    this.ipv6LatencyMs,
    this.ipv6Error,
  });

  final DateTime checkedAtUtc;

  final String? ipv4;
  final double? ipv4LatencyMs;
  final String? ipv4Error;

  final String? ipv6;
  final double? ipv6LatencyMs;
  final String? ipv6Error;
}

class _PublicAddressProbe {
  const _PublicAddressProbe({this.address, this.latencyMs, this.error});

  final String? address;
  final double? latencyMs;
  final String? error;
}
