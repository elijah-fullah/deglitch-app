import 'dart:async';
import 'dart:io';

enum NetworkKind { wifi, mobile, unknown }

class NetworkStateProbe {
  const NetworkStateProbe();

  /// Well-known public addresses. One of them answering is enough.
  static const List<String> _targets = <String>[
    '1.1.1.1',
    '8.8.8.8',
    '223.5.5.5',
  ];

  /// Reads the interface names; no permission or extra plugin is needed.
  Future<NetworkKind> currentKind() async {
    try {
      final interfaces = await NetworkInterface.list();
      final names = interfaces.map((item) => item.name.toLowerCase()).toList();
      bool any(List<String> parts) =>
          names.any((name) => parts.any(name.contains));
      if (any(['wlan', 'wi-fi', 'wifi', 'wlp', 'wlx']) ||
          names.contains('en0')) {
        return NetworkKind.wifi;
      }
      if (any(['rmnet', 'ccmni', 'pdp_ip', 'wwan', 'cellular'])) {
        return NetworkKind.mobile;
      }
    } catch (_) {
      // The network type only refines the choice; it is never required.
    }
    return NetworkKind.unknown;
  }

  Future<bool> internetReachable() async {
    final result = Completer<bool>();
    var remaining = _targets.length;
    for (final host in _targets) {
      unawaited(
        _canConnect(host).then((ok) {
          remaining--;
          if (result.isCompleted) return;
          if (ok) {
            result.complete(true);
          } else if (remaining == 0) {
            result.complete(false);
          }
        }),
      );
    }
    return result.future;
  }

  Future<bool> _canConnect(String host) async {
    try {
      final socket = await Socket.connect(
        host,
        443,
        timeout: const Duration(seconds: 4),
      );
      socket.destroy();
      return true;
    } catch (_) {
      return false;
    }
  }
}
