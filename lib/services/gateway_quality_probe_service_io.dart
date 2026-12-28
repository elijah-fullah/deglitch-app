import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../model/de_glitch_server.dart';
import 'gateway_quality_measurement.dart';
import 'package:flutter_wireguard/flutter_wireguard.dart' show DeGlitchNativeAutoConnect;

class GatewayQualityProbeService {
  GatewayQualityProbeService({
    this.port = defaultPort,
    this.sampleCount = 12,
    this.sampleTimeout = const Duration(milliseconds: 700),
    this.sampleInterval = const Duration(milliseconds: 100),
    Random? random,
  }) : _random = random ?? Random.secure() {
    if (port < 1 || port > 65535) {
      throw ArgumentError.value(port, 'port');
    }
    if (sampleCount < 4 || sampleCount > 30) {
      throw ArgumentError.value(sampleCount, 'sampleCount');
    }
  }

  static const int defaultPort = 51821;
  static const String methodVersion = 'gateway-udp-echo-v1.3-underlay';
  static const String _historyKey = 'deglitch.gateway_quality.history.v1';
  static const int _historyLimitPerGateway = 24;
  static const List<int> _magic = [0x44, 0x47, 0x50, 0x31]; // DGP1

  final int port;
  final int sampleCount;
  final Duration sampleTimeout;
  final Duration sampleInterval;
  final Random _random;

  Future<List<GatewayQualityMeasurement>> probeAll({
    bool persistHistory = true,
    bool measuredWhileDglitchTunnelActive = false,
    String? activeDglitchServerId,
    bool independentUnderlay = false,
  }) async {
    _ensureSupportedPlatform();
    final measurements = await Future.wait(
      DeGlitchServerCatalogue.servers.map(
        (server) => probeServer(
          server,
          measuredWhileDglitchTunnelActive:
              measuredWhileDglitchTunnelActive,
          activeDglitchServerId: activeDglitchServerId,
          independentUnderlay: independentUnderlay,
        ),
      ),
      eagerError: false,
    );
    if (persistHistory) await _appendHistory(measurements);
    return List.unmodifiable(measurements);
  }

  /// Persists a single post-connect verification window in the same local
  /// history used by Diagnostics and the gateway health cards.
  Future<void> recordMeasurement(GatewayQualityMeasurement measurement) =>
      _appendHistory([measurement]);

  // Public IPv4 addresses are verified deployment addresses. They are only
  // fallback probe targets when a candidate's configured IPv6 endpoint does
  // not produce enough replies; WireGuard connection endpoints remain IPv6.
  static const Map<String, String> _ipv4FallbackByEndpoint = {
    'sg-do-01': '143.198.198.246',
    'uk-lon-01': '144.126.237.195',
    'us-nyc-01': '167.71.92.239',
  };

  Future<GatewayQualityMeasurement> probeServer(
    DeGlitchServer server, {
    bool measuredWhileDglitchTunnelActive = false,
    String? activeDglitchServerId,
    bool independentUnderlay = false,
  }) async {
    _ensureSupportedPlatform();
    final started = DateTime.now().toUtc();
    final candidates = <InternetAddress>[];
    // IPv4 is the currently verified client probe path for this fleet. Keep
    // the configured public IPv6 address as fallback for IPv6-only networks.
    final fallbackHost = _ipv4FallbackByEndpoint[server.endpointId];
    final ipv4 = fallbackHost == null
        ? null
        : InternetAddress.tryParse(fallbackHost);
    if (ipv4 != null) candidates.add(ipv4);
    final configuredEndpoint = InternetAddress.tryParse(server.endpointHost);
    if (configuredEndpoint != null &&
        !candidates.any((item) => _sameAddress(item, configuredEndpoint))) {
      candidates.add(configuredEndpoint);
    }

    if (candidates.isEmpty) {
      return _unavailable(
        server,
        started,
        'No literal IPv4 or IPv6 probe target is configured.',
        measuredWhileDglitchTunnelActive: measuredWhileDglitchTunnelActive,
        activeDglitchServerId: activeDglitchServerId,
      );
    }

    GatewayQualityMeasurement? best;
    for (final address in candidates) {
      final measurement = independentUnderlay
          ? await _probeUnderlayAddress(
              server,
              address,
              started,
              measuredWhileDglitchTunnelActive:
                  measuredWhileDglitchTunnelActive,
              activeDglitchServerId: activeDglitchServerId,
            )
          : await _probeAddress(
              server,
              address,
              started,
              measuredWhileDglitchTunnelActive:
                  measuredWhileDglitchTunnelActive,
              activeDglitchServerId: activeDglitchServerId,
            );
      if (best == null || measurement.responses > best.responses) {
        best = measurement;
      }
      // Use the primary IPv6 endpoint whenever it reaches the minimum sample
      // threshold. Only use IPv4 fallback when it produces a better result.
      if (measurement.hasEnoughSamples) return measurement;
    }

    return best ?? _unavailable(
      server,
      started,
      'No probe target was usable.',
      measuredWhileDglitchTunnelActive: measuredWhileDglitchTunnelActive,
      activeDglitchServerId: activeDglitchServerId,
    );
  }

  Future<GatewayQualityMeasurement> _probeUnderlayAddress(
    DeGlitchServer server,
    InternetAddress address,
    DateTime started, {
    required bool measuredWhileDglitchTunnelActive,
    String? activeDglitchServerId,
  }) async {
    try {
      final native = await DeGlitchNativeAutoConnect.instance.probeUnderlay(
        host: address.address,
        port: port,
        samples: sampleCount,
        timeoutMs: sampleTimeout.inMilliseconds,
      );
      return GatewayQualityMeasurement(
        endpointId: server.endpointId,
        gatewayId: server.gatewayId,
        serverId: server.id,
        serverName: server.name,
        targetHost: address.address,
        targetPort: port,
        startedAtUtc: started,
        completedAtUtc: DateTime.now().toUtc(),
        attempts: native.attempts,
        responses: native.responses,
        rttSamplesMs: List.unmodifiable(native.rttSamplesMs),
        methodVersion: methodVersion,
        error: native.error,
        measuredWhileDglitchTunnelActive: measuredWhileDglitchTunnelActive,
        activeDglitchServerId: activeDglitchServerId,
        routeKind: native.isIndependentUnderlay ? 'underlay' : 'unknown',
        interfaceName: native.interfaceName,
        probePlatform: native.platform,
      );
    } catch (error) {
      return GatewayQualityMeasurement(
        endpointId: server.endpointId,
        gatewayId: server.gatewayId,
        serverId: server.id,
        serverName: server.name,
        targetHost: address.address,
        targetPort: port,
        startedAtUtc: started,
        completedAtUtc: DateTime.now().toUtc(),
        attempts: sampleCount,
        responses: 0,
        rttSamplesMs: const [],
        methodVersion: methodVersion,
        error: 'Native underlay probe unavailable: $error',
        measuredWhileDglitchTunnelActive: measuredWhileDglitchTunnelActive,
        activeDglitchServerId: activeDglitchServerId,
        routeKind: 'unknown',
      );
    }
  }

  Future<GatewayQualityMeasurement> _probeAddress(
    DeGlitchServer server,
    InternetAddress address,
    DateTime started, {
    required bool measuredWhileDglitchTunnelActive,
    String? activeDglitchServerId,
  }) async {
    RawDatagramSocket? socket;
    StreamSubscription<RawSocketEvent>? subscription;
    Completer<double?>? pending;
    Uint8List? pendingPacket;
    Stopwatch? pendingStopwatch;
    final samples = <double>[];
    var attempts = 0;
    String? error;

    try {
      final bindAddress = address.type == InternetAddressType.IPv6
          ? InternetAddress.anyIPv6
          : InternetAddress.anyIPv4;
      socket = await RawDatagramSocket.bind(bindAddress, 0)
          .timeout(const Duration(seconds: 3));
      subscription = socket.listen((event) {
        if (event != RawSocketEvent.read) return;
        Datagram? datagram;
        while ((datagram = socket!.receive()) != null) {
          final current = pending;
          final expected = pendingPacket;
          final timer = pendingStopwatch;
          if (current == null || current.isCompleted || expected == null || timer == null) {
            continue;
          }
          if (datagram!.port != port ||
              !_sameAddress(datagram!.address, address) ||
              !_sameBytes(datagram!.data, expected)) {
            continue;
          }
          current.complete(timer.elapsedMicroseconds / 1000.0);
        }
      });

      for (var index = 0; index < sampleCount; index++) {
        // Five packets without an answer: this server is not responding, so
        // do not keep the other servers waiting.
        if (index >= 5 && samples.isEmpty) break;
        attempts++;
        final nonce = List<int>.generate(16, (_) => _random.nextInt(256));
        final packet = Uint8List.fromList([..._magic, ...nonce]);
        final completer = Completer<double?>();
        final stopwatch = Stopwatch()..start();
        pending = completer;
        pendingPacket = packet;
        pendingStopwatch = stopwatch;

        try {
          final sent = socket.send(packet, address, port);
          if (sent != packet.length) {
            completer.complete(null);
          } else {
            final result = await completer.future.timeout(
              sampleTimeout,
              onTimeout: () => null,
            );
            if (result != null && result.isFinite && result >= 0) {
              samples.add(result);
            }
          }
        } on Object catch (exception) {
          error ??= exception.runtimeType.toString();
        } finally {
          stopwatch.stop();
          pending = null;
          pendingPacket = null;
          pendingStopwatch = null;
        }
        if (index + 1 < sampleCount) {
          await Future<void>.delayed(sampleInterval);
        }
      }
    } on Object catch (exception) {
      error = exception.runtimeType.toString();
    } finally {
      await subscription?.cancel();
      socket?.close();
    }

    return GatewayQualityMeasurement(
      endpointId: server.endpointId,
      gatewayId: server.gatewayId,
      serverId: server.id,
      serverName: server.name,
      targetHost: address.address,
      targetPort: port,
      startedAtUtc: started,
      completedAtUtc: DateTime.now().toUtc(),
      attempts: attempts,
      responses: samples.length,
      rttSamplesMs: List.unmodifiable(samples),
      methodVersion: methodVersion,
      error: error,
      measuredWhileDglitchTunnelActive: measuredWhileDglitchTunnelActive,
      activeDglitchServerId: activeDglitchServerId,
      routeKind: measuredWhileDglitchTunnelActive ? 'activeTunnelOrUnknown' : 'unknown',
      probePlatform: defaultTargetPlatform.name,
    );
  }

  Future<List<GatewayQualityMeasurement>> loadLatest() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_historyKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return const [];
      final results = <GatewayQualityMeasurement>[];
      for (final value in decoded.values) {
        if (value is List) {
          final history = value.whereType<Map<String, dynamic>>().toList();
          if (history.isNotEmpty) {
            results.add(GatewayQualityMeasurement.fromMap(history.last));
          }
        }
      }
      return List.unmodifiable(results);
    } catch (_) {
      return const [];
    }
  }

  /// Returns the newest fresh measurement for each gateway that was captured
  /// while no DēGlitch tunnel was reported active. These are the only
  /// measurements suitable for cross-gateway client-path comparison when a
  /// tunnel is currently active. A tunneled probe can take a different route
  /// to every candidate and would make their scores incomparable.
  Future<List<GatewayQualityMeasurement>> loadLatestIndependent({
    DateTime? now,
    Duration maxAge = const Duration(minutes: 5),
  }) async {
    final current = (now ?? DateTime.now().toUtc()).toUtc();
    final latest = <GatewayQualityMeasurement>[];
    for (final server in DeGlitchServerCatalogue.servers) {
      final history = await loadHistory(server.endpointId);
      final candidates = history
          .where(
            (item) =>
                item.isIndependentUnderlay &&
                item.hasEnoughSamples &&
                item.isFresh(now: current, maxAge: maxAge),
          )
          .toList()
        ..sort((a, b) => b.completedAtUtc.compareTo(a.completedAtUtc));
      if (candidates.isNotEmpty) latest.add(candidates.first);
    }
    return List.unmodifiable(latest);
  }

  Future<List<GatewayQualityMeasurement>> loadHistory(String endpointId) async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_historyKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      final values = decoded is Map<String, dynamic>
          ? decoded[endpointId]
          : null;
      if (values is! List) return const [];
      return List.unmodifiable(values.whereType<Map<String, dynamic>>().map(
        GatewayQualityMeasurement.fromMap,
      ));
    } catch (_) {
      return const [];
    }
  }

  Future<void> _appendHistory(List<GatewayQualityMeasurement> measurements) async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_historyKey);
    Map<String, dynamic> data;
    try {
      final decoded = raw == null ? null : jsonDecode(raw);
      data = decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    } catch (_) {
      data = <String, dynamic>{};
    }

    for (final measurement in measurements) {
      final old = data[measurement.endpointId];
      final history = old is List
          ? old.whereType<Map<String, dynamic>>().toList()
          : <Map<String, dynamic>>[];
      history.add(measurement.toMap());
      if (history.length > _historyLimitPerGateway) {
        history.removeRange(0, history.length - _historyLimitPerGateway);
      }
      data[measurement.endpointId] = history;
    }
    await preferences.setString(_historyKey, jsonEncode(data));
  }

  GatewayQualityMeasurement _unavailable(
    DeGlitchServer server,
    DateTime started,
    String message, {
    bool measuredWhileDglitchTunnelActive = false,
    String? activeDglitchServerId,
  }) => GatewayQualityMeasurement(
    endpointId: server.endpointId,
    gatewayId: server.gatewayId,
    serverId: server.id,
    serverName: server.name,
    targetHost: server.endpointHost,
    targetPort: port,
    startedAtUtc: started,
    completedAtUtc: DateTime.now().toUtc(),
    attempts: sampleCount,
    responses: 0,
    rttSamplesMs: const [],
    methodVersion: methodVersion,
    error: message,
    measuredWhileDglitchTunnelActive: measuredWhileDglitchTunnelActive,
    activeDglitchServerId: activeDglitchServerId,
  );

  void _ensureSupportedPlatform() {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.windows &&
            defaultTargetPlatform != TargetPlatform.iOS &&
            defaultTargetPlatform != TargetPlatform.macOS &&
            defaultTargetPlatform != TargetPlatform.linux)) {
      throw UnsupportedError(
        'Gateway UDP probes require a supported native DēGlitch platform.',
      );
    }
  }

  bool _sameAddress(InternetAddress left, InternetAddress right) {
    if (left.type != right.type || left.rawAddress.length != right.rawAddress.length) {
      return false;
    }
    for (var index = 0; index < left.rawAddress.length; index++) {
      if (left.rawAddress[index] != right.rawAddress[index]) return false;
    }
    return true;
  }

  bool _sameBytes(List<int> left, List<int> right) {
    if (left.length != right.length) return false;
    for (var index = 0; index < left.length; index++) {
      if (left[index] != right[index]) return false;
    }
    return true;
  }
}
