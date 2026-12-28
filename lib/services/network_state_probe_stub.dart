enum NetworkKind { wifi, mobile, unknown }

class NetworkStateProbe {
  const NetworkStateProbe();

  Future<NetworkKind> currentKind() async => NetworkKind.unknown;

  Future<bool> internetReachable() async => true;
}
