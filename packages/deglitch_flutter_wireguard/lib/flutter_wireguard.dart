/// flutter_wireguard public API.
///
/// All operations are top-level functions; there is no facade object to
/// instantiate. Status events are exposed as a single broadcast [Stream] that
/// any number of listeners can attach to.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

export 'src/autoconnect_native.dart' show DeGlitchNativeAutoConnect, UnderlayProbeResult;

import 'src/messages.g.dart';

export 'src/messages.g.dart'
    show TunnelStatus, TunnelState, BackendInfo, BackendKind;
export 'src/keys.dart';

final WireguardHostApi _host = WireguardHostApi();
const MethodChannel _darwinTunnelChannel = MethodChannel('flutter_wireguard_darwin');
bool _darwinEventsRegistered = false;

bool get _usesDarwinBackend => !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.iOS ||
     defaultTargetPlatform == TargetPlatform.macOS);

TunnelState _darwinState(Object? value) {
  switch ((value as String? ?? 'DOWN').toUpperCase()) {
    case 'UP': return TunnelState.up;
    case 'TOGGLE': return TunnelState.toggle;
    default: return TunnelState.down;
  }
}

TunnelStatus _darwinStatus(Map<Object?, Object?>? map) {
  if (map == null) {
    throw PlatformException(code: 'empty_native_status', message: 'Darwin VPN provider returned no status.');
  }
  return TunnelStatus(
    name: map['name'] as String? ?? 'deglitch',
    state: _darwinState(map['state']),
    rx: (map['rx'] as num?)?.toInt() ?? 0,
    tx: (map['tx'] as num?)?.toInt() ?? 0,
    handshake: (map['handshake'] as num?)?.toInt() ?? 0,
  );
}

void _ensureDarwinEventsRegistered() {
  if (!_usesDarwinBackend || _darwinEventsRegistered) return;
  _darwinTunnelChannel.setMethodCallHandler((call) async {
    if (call.method == 'onTunnelStatus' && call.arguments is Map) {
      final status = _darwinStatus(Map<Object?, Object?>.from(call.arguments as Map));
      if (!_statusController.isClosed) _statusController.add(status);
    }
    return null;
  });
  _darwinEventsRegistered = true;
}
final StreamController<TunnelStatus> _statusController =
    StreamController<TunnelStatus>.broadcast(
  onListen: _ensureFlutterApiRegistered,
);

bool _flutterApiRegistered = false;
void _ensureFlutterApiRegistered() {
  if (_usesDarwinBackend) {
    _ensureDarwinEventsRegistered();
    return;
  }
  if (_flutterApiRegistered) return;
  WireguardFlutterApi.setUp(_FlutterApiAdapter(_statusController));
  _flutterApiRegistered = true;
}

class _FlutterApiAdapter implements WireguardFlutterApi {
  _FlutterApiAdapter(this._sink);
  final StreamController<TunnelStatus> _sink;
  @override
  void onTunnelStatus(TunnelStatus status) {
    if (!_sink.isClosed) _sink.add(status);
  }
}

/// Bring tunnel [name] up using the supplied wg-quick / wg-config string.
///
/// Throws [PlatformException] if the backend rejects the config or fails to
/// establish the tunnel.
Future<void> start(String name, String config) async {
  if (_usesDarwinBackend) {
    _ensureDarwinEventsRegistered();
    await _darwinTunnelChannel.invokeMethod<void>('start', <String, Object>{
      'name': name,
      'config': config,
    });
    return;
  }
  await _host.start(name, config);
}

/// Bring tunnel [name] down. No-op if it is already down or unknown.
Future<void> stop(String name) async {
  if (_usesDarwinBackend) {
    await _darwinTunnelChannel.invokeMethod<void>('stop', <String, Object>{'name': name});
    return;
  }
  await _host.stop(name);
}

/// Snapshot of [name]'s current state and traffic counters.
Future<TunnelStatus> status(String name) async {
  if (_usesDarwinBackend) {
    final map = await _darwinTunnelChannel.invokeMapMethod<Object?, Object?>('status');
    return _darwinStatus(map);
  }
  return _host.status(name);
}

/// Names of every tunnel known to the backend in this process lifetime.
Future<List<String>> tunnelNames() async {
  if (_usesDarwinBackend) {
    final names = await _darwinTunnelChannel.invokeListMethod<Object?>('tunnelNames');
    return (names ?? const <Object?>[]).whereType<String>().toList(growable: false);
  }
  return _host.tunnelNames();
}

/// Identifies the active backend (e.g. kernel vs userspace).
Future<BackendInfo> backend() async {
  if (_usesDarwinBackend) {
    final map = await _darwinTunnelChannel.invokeMapMethod<Object?, Object?>('backend');
    final kind = (map?['kind'] as String? ?? 'unknown').toLowerCase();
    return BackendInfo(
      kind: kind == 'userspace' ? BackendKind.userspace : BackendKind.unknown,
      detail: map?['detail'] as String? ?? 'WireGuardKit Packet Tunnel Provider',
    );
  }
  return _host.backend();
}

/// Live status updates pushed by the platform side.
///
/// The stream is broadcast and lazily registers the underlying platform
/// receiver on first subscription.
Stream<TunnelStatus> statusStream() => _statusController.stream;
