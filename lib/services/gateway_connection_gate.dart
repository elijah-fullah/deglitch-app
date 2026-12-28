import 'dart:async';

/// Lets one automatic connection attempt run at a time.
///
/// The Auto-connect button and the background supervisor both react to the
/// same setting. Without this they started two tunnels at once and kept
/// stopping each other.
class GatewayConnectionGate {
  GatewayConnectionGate._();

  static Future<void> _last = Future<void>.value();

  static Future<T> run<T>(Future<T> Function() action) async {
    final previous = _last;
    final finished = Completer<void>();
    _last = finished.future;
    await previous;
    try {
      return await action();
    } finally {
      finished.complete();
    }
  }
}
