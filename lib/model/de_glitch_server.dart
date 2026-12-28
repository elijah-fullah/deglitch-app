/// Local connection identities for the three independent DēGlitch gateways.
///
/// Each entry maps one device-side WireGuard client profile to exactly one
/// gateway. A client profile is not itself a gateway: endpointId and gatewayId
/// identify the infrastructure, while id identifies this app's client profile.
/// The bundled .conf files are development credentials only.
class DeGlitchServer {
  const DeGlitchServer({
    required this.id,
    required this.endpointId,
    required this.gatewayId,
    required this.name,
    required this.city,
    required this.country,
    required this.flag,
    required this.assetConfigPath,
    required this.ipv4Cidr,
    required this.ipv6Cidr,
    required this.endpointHost,
    required this.endpointPort,
    required this.qualityProbeHost,
    required this.serverPublicKey,
    this.description = 'Secure dual-stack DēGlitch VPN gateway',
  });

  /// Device-side client profile ID. This is what WireGuardService stores.
  final String id;

  /// Stable public catalogue identity for this endpoint and underlying VPS.
  final String endpointId;
  final String gatewayId;

  final String name;
  final String city;
  final String country;
  final String flag;
  final String assetConfigPath;

  /// This client's own tunnel addresses, not the gateway interface addresses.
  final String ipv4Cidr;
  final String ipv6Cidr;

  /// Public IPv6 transport endpoint and the corresponding gateway public key.
  /// The client tunnel itself carries both IPv4 and IPv6 traffic.
  final String endpointHost;
  final int endpointPort;
  /// Public IPv4 address of the DGP1 responder. It is intentionally separate
  /// from the WireGuard transport endpoint, which may be IPv6.
  final String qualityProbeHost;
  final String serverPublicKey;

  String get wireGuardEndpoint => '[$endpointHost]:$endpointPort';

  final String description;
}

class DeGlitchServerCatalogue {
  DeGlitchServerCatalogue._();

  static const String singaporeServerId = 'deglitch-client-04-v2';
  static const String londonServerId = 'deglitch-london-client-01';

  /// Used by onboarding and before any server has been compared.
  /// The recommended server is dynamic: see ServerRecommendationService.
  static const String defaultServerId = londonServerId;

  /// Old profile IDs are accepted only as migration aliases. They all resolve
  /// to the single Singapore gateway; they are never exposed as separate
  /// server locations.
  static const Map<String, String> _legacyServerIdAliases = {
    'singapore-01': singaporeServerId,
    'singapore-02': singaporeServerId,
    'singapore-03': singaporeServerId,
    'singapore-04': singaporeServerId,
    'singapore-05': singaporeServerId,
  };

  static const List<DeGlitchServer> servers = [
    DeGlitchServer(
      id: singaporeServerId,
      endpointId: 'sg-do-01',
      gatewayId: 'deglitch-sg-gateway-01',
      name: 'Singapore',
      city: 'Singapore',
      country: 'Singapore',
      flag: '🇸🇬',
      assetConfigPath: 'assets/wireguard/dev/deglitch-client-04-v2.conf',
      ipv4Cidr: '10.66.0.5/32',
      ipv6Cidr: 'fd66:666:666::5/128',
      endpointHost: '2400:6180:0:d2:0:3:5062:c001',
      endpointPort: 51820,
      qualityProbeHost: '143.198.198.246',
      serverPublicKey: '8ChotgksW3E0Z9hF4WCyzKAvbXFmnDDxt7fGxxWx+yg=',
      description: 'Singapore gateway · verified dual-stack connection',
    ),
    DeGlitchServer(
      id: londonServerId,
      endpointId: 'uk-lon-01',
      gatewayId: 'deglitch-uk-europe-gateway-01',
      name: 'London',
      city: 'London',
      country: 'United Kingdom',
      flag: '🇬🇧',
      assetConfigPath:
          'assets/wireguard/dev/deglitch-london-client-01-ipv6.conf',
      ipv4Cidr: '10.68.0.2/32',
      ipv6Cidr: 'fd66:666:668::2/128',
      endpointHost: '2a03:b0c0:1:e0::2:1fe8:8001',
      endpointPort: 51820,
      qualityProbeHost: '144.126.237.195',
      serverPublicKey: '40ryPuVDfIWjIyP5W1Tz/iiHOm3LIBXn03HeIEpLbCw=',
      description: 'London gateway · independent dual-stack VPS',
    ),
    DeGlitchServer(
      id: 'deglitch-nyc-client-01',
      endpointId: 'us-nyc-01',
      gatewayId: 'deglitch-us-east-gateway-01',
      name: 'New York City',
      city: 'New York City',
      country: 'United States',
      flag: '🇺🇸',
      assetConfigPath: 'assets/wireguard/dev/deglitch-nyc-client-01.conf',
      ipv4Cidr: '10.67.0.2/32',
      ipv6Cidr: 'fd66:666:667::2/128',
      endpointHost: '2604:a880:800:14:0:4:794:d000',
      endpointPort: 51820,
      qualityProbeHost: '167.71.92.239',
      serverPublicKey: 'tMdAkjfnh+H2ZFc23Yy9uUAJJIwSztn+986FqL/FbgY=',
      description: 'New York City gateway · independent dual-stack VPS',
    ),
  ];

  /// Resolves pre-three-gateway IDs to the one current Singapore location.
  static String canonicalId(String id) => _legacyServerIdAliases[id] ?? id;

  static bool containsId(String id) {
    final canonical = canonicalId(id);
    return servers.any((server) => server.id == canonical);
  }

  static bool isCurrentId(String id) =>
      servers.any((server) => server.id == id);

  static DeGlitchServer byId(String id) {
    final canonical = canonicalId(id);
    return servers.firstWhere(
      (server) => server.id == canonical,
      orElse: () =>
          servers.firstWhere((server) => server.id == defaultServerId),
    );
  }

  static DeGlitchServer? byGatewayId(String gatewayId) {
    for (final server in servers) {
      if (server.gatewayId == gatewayId) return server;
    }
    return null;
  }

  static DeGlitchServer? byEndpointId(String endpointId) {
    for (final server in servers) {
      if (server.endpointId == endpointId) return server;
    }
    return null;
  }
}
