import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import 'android_network_probe_service.dart';

/// Foreground, user-requested diagnostics selected from the saved activity.
///
/// Supported native platforms: Android, iOS, Windows, macOS and Linux. No probes run in the
/// background, and this service never changes VPN tunnel state.
///
/// Important measurement boundaries:
/// - STUN results describe probes to a general public test endpoint. They are
///   not measurements to a particular game server or DēGlitch gateway.
/// - UDP probe loss is the percentage of STUN requests without a reply. It is
///   not presented as universal IP packet loss.
/// - The RTT-variation value is the mean absolute difference between adjacent
///   successful STUN RTT samples; it is not RTP inter-arrival jitter.
/// - Throughput is a bounded transfer against Cloudflare's public speed-test
///   edge. The app does not upload user content, only generated test bytes.
///
/// This service never changes VPN state or starts background monitoring.
class ActivityAwareDiagnosticsService {
  /// Latest successful foreground diagnostic run shared by the Dashboard,
  /// Diagnostics page and AI Assistant within this app process.
  ///
  /// The snapshot is intentionally in-memory: it is not a gateway-agent
  /// observation and is not persisted as trusted server health. Consumers
  /// must still check [ActivityAwareDiagnosticsResult.completedAtUtc] and
  /// label public probe values by their actual measurement target.
  static final ValueNotifier<ActivityAwareDiagnosticsResult?> latestResult =
      ValueNotifier<ActivityAwareDiagnosticsResult?>(null);

  ActivityAwareDiagnosticsService({
    AndroidNetworkProbeService? baseProbe,
    this.stunHost = 'stun.l.google.com',
    this.stunPort = 19302,
    Uri? downloadUri,
    Uri? uploadUri,
    HttpClient Function()? httpClientFactory,
  }) : downloadUri =
           downloadUri ?? Uri.https('speed.cloudflare.com', '/__down'),
       uploadUri = uploadUri ?? Uri.https('speed.cloudflare.com', '/__up'),
       _baseProbe =
           baseProbe ??
           AndroidNetworkProbeService(
             dnsCount: 2,
             timeout: const Duration(seconds: 3),
           ),
       _httpClientFactory = httpClientFactory ?? (() => HttpClient());

  static const String methodVersion = 'activity-aware-device-0.3.0';
  static const String throughputProvider = 'Cloudflare speed test edge';
  static const String udpTargetRole = 'general_public_stun_test_endpoint';
  static const Duration _udpTimeout = Duration(milliseconds: 450);
  static const Duration _transferTimeout = Duration(seconds: 9);

  final AndroidNetworkProbeService _baseProbe;
  final String stunHost;
  final int stunPort;
  final Uri downloadUri;
  final Uri uploadUri;
  final HttpClient Function() _httpClientFactory;
  final Random _random = Random.secure();

  Future<ActivityAwareDiagnosticsResult> collectForActivity({
    required String activity,
  }) async {
    if (kIsWeb || !const {
      TargetPlatform.android, TargetPlatform.iOS, TargetPlatform.windows,
      TargetPlatform.macOS, TargetPlatform.linux,
    }.contains(defaultTargetPlatform)) {
      throw UnsupportedError(
        'Activity-aware diagnostics require a supported native DēGlitch app.',
      );
    }

    final profile = _profileFor(activity);
    final startedAtUtc = DateTime.now().toUtc();
    final base = await _baseProbe.collectWindow();

    final udp = await _collectUdpWindow(profile.udpProbeCount);
    final throughput = await _collectThroughput(
      downloadBytes: profile.downloadBytes,
      uploadBytes: profile.uploadBytes,
    );

    final completedAtUtc = DateTime.now().toUtc();
    final warnings = <String>[
      ...base.warnings,
      ...udp.warnings,
      ...throughput.warnings,
    ];

    if (udp.attempts > 0 && udp.responses == 0) {
      warnings.add(
        'The UDP test endpoint did not answer. UDP may be blocked or the '
        'test endpoint may be unavailable; this is not proof of general packet loss.',
      );
    }
    if (throughput.downloadMbps == null || throughput.uploadMbps == null) {
      warnings.add(
        'One or both bounded throughput transfers were unavailable. '
        'Those values were left unreported.',
      );
    }

    final result = ActivityAwareDiagnosticsResult(
      activity: activity,
      startedAtUtc: startedAtUtc,
      completedAtUtc: completedAtUtc,
      baseWindow: base,
      udpProbeAttempts: udp.attempts,
      udpProbeResponses: udp.responses,
      udpProbeLossPct: udp.lossPct,
      udpRttMedianMs: _median(udp.rttSamplesMs),
      udpRttP95Ms: _percentile95(udp.rttSamplesMs),
      udpRttVariationMs: _meanAbsoluteSuccessiveDelta(udp.rttSamplesMs),
      udpProbeTargetRole: udpTargetRole,
      downloadMbps: throughput.downloadMbps,
      uploadMbps: throughput.uploadMbps,
      downloadBytes: throughput.downloadBytes,
      uploadBytes: throughput.uploadBytes,
      throughputProvider: throughputProvider,
      warnings: List.unmodifiable(warnings),
    );

    // Publish only a completed result. If a probe fails before this point,
    // consumers keep the previous snapshot and its original timestamp.
    latestResult.value = result;
    return result;
  }

  _ActivityTestProfile _profileFor(String activity) {
    return switch (activity) {
      'Gaming' => const _ActivityTestProfile(
        udpProbeCount: 10,
        downloadBytes: 256 * 1024,
        uploadBytes: 128 * 1024,
      ),
      'Video Call' || 'Video Calls' => const _ActivityTestProfile(
        udpProbeCount: 8,
        downloadBytes: 512 * 1024,
        uploadBytes: 512 * 1024,
      ),
      'Streaming' => const _ActivityTestProfile(
        udpProbeCount: 4,
        downloadBytes: 1024 * 1024,
        uploadBytes: 256 * 1024,
      ),
      'Studying' => const _ActivityTestProfile(
        udpProbeCount: 5,
        downloadBytes: 512 * 1024,
        uploadBytes: 256 * 1024,
      ),
      'Development' => const _ActivityTestProfile(
        udpProbeCount: 5,
        downloadBytes: 512 * 1024,
        uploadBytes: 512 * 1024,
      ),
      'Browsing' => const _ActivityTestProfile(
        udpProbeCount: 4,
        downloadBytes: 256 * 1024,
        uploadBytes: 128 * 1024,
      ),
      'Travel' => const _ActivityTestProfile(
        udpProbeCount: 6,
        downloadBytes: 512 * 1024,
        uploadBytes: 256 * 1024,
      ),
      _ => const _ActivityTestProfile(
        udpProbeCount: 4,
        downloadBytes: 256 * 1024,
        uploadBytes: 128 * 1024,
      ),
    };
  }

  Future<_UdpWindow> _collectUdpWindow(int attempts) async {
    InternetAddress address;
    try {
      final addresses = await InternetAddress.lookup(
        stunHost,
        type: InternetAddressType.IPv4,
      ).timeout(const Duration(seconds: 3));
      if (addresses.isEmpty) {
        return _UdpWindow.unavailable(
          'Could not resolve the UDP test endpoint.',
        );
      }
      address = addresses.first;
    } on Object {
      return _UdpWindow.unavailable('Could not resolve the UDP test endpoint.');
    }

    final samples = <double>[];
    for (var i = 0; i < attempts; i++) {
      final sample = await _probeStun(address);
      if (sample != null && sample.isFinite && sample >= 0) {
        samples.add(sample);
      }
    }

    final responses = samples.length;
    final lossPct = attempts == 0
        ? null
        : ((attempts - responses) / attempts) * 100.0;
    final warnings = <String>[];
    if (responses < attempts) {
      warnings.add('UDP test endpoint replies: $responses/$attempts.');
    }
    if (responses < 2) {
      warnings.add(
        'At least two successful UDP samples are needed to calculate RTT variation.',
      );
    }

    return _UdpWindow(
      attempts: attempts,
      responses: responses,
      lossPct: lossPct,
      rttSamplesMs: List.unmodifiable(samples),
      warnings: List.unmodifiable(warnings),
    );
  }

  Future<double?> _probeStun(InternetAddress address) async {
    RawDatagramSocket socket;
    try {
      socket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        0,
      ).timeout(const Duration(seconds: 2));
    } on Object {
      return null;
    }

    final transactionId = List<int>.generate(12, (_) => _random.nextInt(256));
    final request = Uint8List(20);
    ByteData.sublistView(request)
      ..setUint16(0, 0x0001) // Binding Request
      ..setUint16(2, 0)
      ..setUint32(4, 0x2112A442);
    request.setRange(8, 20, transactionId);

    final completer = Completer<double?>();
    final stopwatch = Stopwatch();
    late final StreamSubscription<RawSocketEvent> subscription;

    subscription = socket.listen(
      (event) {
        if (event != RawSocketEvent.read || completer.isCompleted) return;
        final datagram = socket.receive();
        if (datagram == null || datagram.address.address != address.address)
          return;
        final bytes = datagram.data;
        if (bytes.length < 20) return;
        final response = ByteData.sublistView(bytes);
        if (response.getUint16(0) != 0x0101 ||
            response.getUint32(4) != 0x2112A442) {
          return;
        }
        for (var i = 0; i < 12; i++) {
          if (bytes[8 + i] != transactionId[i]) return;
        }
        stopwatch.stop();
        completer.complete(stopwatch.elapsedMicroseconds / 1000.0);
      },
      onError: (Object _) {
        if (!completer.isCompleted) completer.complete(null);
      },
    );

    try {
      stopwatch.start();
      final sent = socket.send(request, address, stunPort);
      if (sent != request.length) return null;
      return await completer.future.timeout(_udpTimeout, onTimeout: () => null);
    } on Object {
      return null;
    } finally {
      stopwatch.stop();
      await subscription.cancel();
      socket.close();
    }
  }

  Future<_ThroughputWindow> _collectThroughput({
    required int downloadBytes,
    required int uploadBytes,
  }) async {
    final warnings = <String>[];
    final download = await _measureDownload(downloadBytes);
    if (download == null)
      warnings.add('Download throughput test did not complete.');
    final upload = await _measureUpload(uploadBytes);
    if (upload == null)
      warnings.add('Upload throughput test did not complete.');
    return _ThroughputWindow(
      downloadMbps: download?.mbps,
      uploadMbps: upload?.mbps,
      downloadBytes: download?.bytes,
      uploadBytes: upload?.bytes,
      warnings: List.unmodifiable(warnings),
    );
  }

  Future<_TransferResult?> _measureDownload(int requestedBytes) async {
    final client = _httpClientFactory()
      ..connectionTimeout = const Duration(seconds: 4)
      ..idleTimeout = _transferTimeout;
    final stopwatch = Stopwatch();
    try {
      final uri = downloadUri.replace(
        queryParameters: {
          ...downloadUri.queryParameters,
          'bytes': '$requestedBytes',
          'cacheBust': DateTime.now().microsecondsSinceEpoch.toString(),
        },
      );
      final request = await client.getUrl(uri).timeout(_transferTimeout);
      request.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
      final response = await request.close().timeout(_transferTimeout);
      if (response.statusCode < 200 || response.statusCode >= 300) return null;
      // Start after the connection and response headers so request setup does
      // not dominate this short body-transfer measurement.
      stopwatch.start();
      final receivedBytes = await response
          .fold<int>(0, (total, chunk) => total + chunk.length)
          .timeout(_transferTimeout);
      stopwatch.stop();
      if (receivedBytes <= 0 || stopwatch.elapsedMicroseconds <= 0) return null;
      final seconds = stopwatch.elapsedMicroseconds / 1000000.0;
      return _TransferResult(
        bytes: receivedBytes,
        mbps: (receivedBytes * 8) / seconds / 1000000.0,
      );
    } on Object {
      return null;
    } finally {
      stopwatch.stop();
      client.close(force: true);
    }
  }

  Future<_TransferResult?> _measureUpload(int requestedBytes) async {
    final client = _httpClientFactory()
      ..connectionTimeout = const Duration(seconds: 4)
      ..idleTimeout = _transferTimeout;
    final stopwatch = Stopwatch();
    try {
      final uri = uploadUri.replace(
        queryParameters: {
          ...uploadUri.queryParameters,
          'cacheBust': DateTime.now().microsecondsSinceEpoch.toString(),
        },
      );
      final payload = Uint8List.fromList(
        List<int>.generate(requestedBytes, (_) => _random.nextInt(256)),
      );
      final request = await client.postUrl(uri).timeout(_transferTimeout);
      request.headers
        ..contentType = ContentType.binary
        ..set(HttpHeaders.cacheControlHeader, 'no-cache');
      request.contentLength = payload.length;
      stopwatch.start();
      request.add(payload);
      final response = await request.close().timeout(_transferTimeout);
      await response.drain<void>().timeout(_transferTimeout);
      stopwatch.stop();
      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          stopwatch.elapsedMicroseconds <= 0) {
        return null;
      }
      final seconds = stopwatch.elapsedMicroseconds / 1000000.0;
      return _TransferResult(
        bytes: payload.length,
        mbps: (payload.length * 8) / seconds / 1000000.0,
      );
    } on Object {
      return null;
    } finally {
      stopwatch.stop();
      client.close(force: true);
    }
  }

  double? _median(List<double> values) {
    if (values.isEmpty) return null;
    final sorted = [...values]..sort();
    final middle = sorted.length ~/ 2;
    if (sorted.length.isOdd) return sorted[middle];
    return (sorted[middle - 1] + sorted[middle]) / 2.0;
  }

  double? _percentile95(List<double> values) {
    if (values.isEmpty) return null;
    final sorted = [...values]..sort();
    final index = max(0, (sorted.length * 0.95).ceil() - 1);
    return sorted[index];
  }

  double? _meanAbsoluteSuccessiveDelta(List<double> values) {
    if (values.length < 2) return null;
    var total = 0.0;
    for (var i = 1; i < values.length; i++) {
      total += (values[i] - values[i - 1]).abs();
    }
    return total / (values.length - 1);
  }
}

class ActivityAwareDiagnosticsResult {
  const ActivityAwareDiagnosticsResult({
    required this.activity,
    required this.startedAtUtc,
    required this.completedAtUtc,
    required this.baseWindow,
    required this.udpProbeAttempts,
    required this.udpProbeResponses,
    required this.udpProbeLossPct,
    required this.udpRttMedianMs,
    required this.udpRttP95Ms,
    required this.udpRttVariationMs,
    required this.udpProbeTargetRole,
    required this.downloadMbps,
    required this.uploadMbps,
    required this.downloadBytes,
    required this.uploadBytes,
    required this.throughputProvider,
    required this.warnings,
  });

  final String activity;
  final DateTime startedAtUtc;
  final DateTime completedAtUtc;
  final AndroidNetworkProbeWindow baseWindow;
  final int udpProbeAttempts;
  final int udpProbeResponses;
  final double? udpProbeLossPct;
  final double? udpRttMedianMs;
  final double? udpRttP95Ms;
  final double? udpRttVariationMs;
  final String udpProbeTargetRole;
  final double? downloadMbps;
  final double? uploadMbps;
  final int? downloadBytes;
  final int? uploadBytes;
  final String throughputProvider;
  final List<String> warnings;

  /// Scalar allowlisted values sent to the authenticated assistant API.
  Map<String, Object?> toAssistantNetworkFields() => {
    if (baseWindow.features.dnsRttMeanMs != null)
      'dns_latency_ms': baseWindow.features.dnsRttMeanMs,
    'dns_success_rate': baseWindow.features.dnsSuccessRate,
    'tcp_connect_success': baseWindow.tcpConnected,
    if (baseWindow.tcpConnectMs != null)
      'tcp_connect_ms': baseWindow.tcpConnectMs,
    if (baseWindow.httpsStatusCode != null)
      'https_status_code': baseWindow.httpsStatusCode,
    if (baseWindow.httpsTotalMs != null)
      'https_total_ms': baseWindow.httpsTotalMs,
    if (udpRttMedianMs != null) 'udp_probe_rtt_median_ms': udpRttMedianMs,
    if (udpRttP95Ms != null) 'udp_probe_rtt_p95_ms': udpRttP95Ms,
    if (udpRttVariationMs != null)
      'udp_probe_rtt_variation_ms': udpRttVariationMs,
    if (udpProbeLossPct != null) 'udp_probe_loss_pct': udpProbeLossPct,
    'udp_probe_attempts': udpProbeAttempts,
    'udp_probe_responses': udpProbeResponses,
    if (downloadMbps != null) 'download_mbps': downloadMbps,
    if (uploadMbps != null) 'upload_mbps': uploadMbps,
    if (downloadBytes != null) 'download_bytes': downloadBytes,
    if (uploadBytes != null) 'upload_bytes': uploadBytes,
    'measurement_method_version': ActivityAwareDiagnosticsService.methodVersion,
    'measurement_observed_at_utc': completedAtUtc.toIso8601String(),
    'udp_probe_target_role': udpProbeTargetRole,
    'throughput_provider': throughputProvider,
    'throughput_status': downloadMbps != null || uploadMbps != null
        ? 'partially_or_fully_measured'
        : 'unavailable',
    'diagnostic_status': 'completed',
    if (warnings.isNotEmpty)
      'diagnostic_warning_summary': warnings.take(4).join(' '),
  };
}

class _ActivityTestProfile {
  const _ActivityTestProfile({
    required this.udpProbeCount,
    required this.downloadBytes,
    required this.uploadBytes,
  });
  final int udpProbeCount;
  final int downloadBytes;
  final int uploadBytes;
}

class _UdpWindow {
  const _UdpWindow({
    required this.attempts,
    required this.responses,
    required this.lossPct,
    required this.rttSamplesMs,
    required this.warnings,
  });
  factory _UdpWindow.unavailable(String warning) => _UdpWindow(
    attempts: 0,
    responses: 0,
    lossPct: null,
    rttSamplesMs: const [],
    warnings: [warning],
  );
  final int attempts;
  final int responses;
  final double? lossPct;
  final List<double> rttSamplesMs;
  final List<String> warnings;
}

class _ThroughputWindow {
  const _ThroughputWindow({
    required this.downloadMbps,
    required this.uploadMbps,
    required this.downloadBytes,
    required this.uploadBytes,
    required this.warnings,
  });
  final double? downloadMbps;
  final double? uploadMbps;
  final int? downloadBytes;
  final int? uploadBytes;
  final List<String> warnings;
}

class _TransferResult {
  const _TransferResult({required this.bytes, required this.mbps});
  final int bytes;
  final double mbps;
}
