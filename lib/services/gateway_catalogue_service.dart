import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../model/de_glitch_server.dart';

/// Public, non-secret metadata for one VPN endpoint.
///
/// A gateway may expose more than one endpoint. Several client profile IDs
/// may point to the same gateway; they are never counted as independent
/// gateway candidates.
class GatewayCatalogueEntry {
  const GatewayCatalogueEntry({
    required this.endpointId,
    required this.gatewayId,
    required this.displayName,
    required this.city,
    required this.region,
    required this.country,
    required this.countryCode,
    required this.protocol,
    required this.enabled,
    required this.publicationStatus,
    required this.operationalStatus,
    required this.recommendationEligible,
    this.clientProfileId,
    this.endpointHost,
    this.endpointPort,
    this.expectedEgressIpv4s = const [],
    this.expectedEgressIpv6s = const [],
    this.healthObservedAt,
    this.latencyMs,
    this.packetLossPercent,
    this.jitterMs,
    this.throughputMbps,
    this.updatedAt,
    this.agentObservedAt,
    this.agentVersion,
    this.cpuPercent,
    this.memoryPercent,
    this.inboundMbps,
    this.outboundMbps,
    this.activeTunnelCount,
    this.capacityState,
  });

  final String endpointId;
  final String gatewayId;
  final String displayName;
  final String city;
  final String region;
  final String country;
  final String countryCode;
  final String protocol;
  final bool enabled;
  final String publicationStatus;
  final String operationalStatus;
  final bool recommendationEligible;

  /// Explicit, non-secret mapping from this endpoint to a local client
  /// profile ID. It is required before the UI may connect through this entry.
  /// A gateway ID and a client profile ID are not interchangeable.
  final String? clientProfileId;

  /// Public WireGuard endpoint metadata only. Never store profile text,
  /// private keys or per-install peer credentials in this catalogue.
  final String? endpointHost;
  final int? endpointPort;
  final List<String> expectedEgressIpv4s;
  final List<String> expectedEgressIpv6s;

  /// Optional server-side health observations. Null means not measured.
  final DateTime? healthObservedAt;
  final double? latencyMs;
  final double? packetLossPercent;
  final double? jitterMs;
  final double? throughputMbps;
  final DateTime? updatedAt;

  /// Operational/capacity heartbeat published by the authenticated gateway
  /// agent. These fields are distinct from client-side quality probes.
  final DateTime? agentObservedAt;
  final String? agentVersion;
  final double? cpuPercent;
  final double? memoryPercent;
  final double? inboundMbps;
  final double? outboundMbps;
  final int? activeTunnelCount;
  final String? capacityState;

  bool isHealthFresh({
    DateTime? now,
    Duration maxAge = const Duration(minutes: 5),
  }) {
    final observed = healthObservedAt;
    if (observed == null) return false;

    final age = (now ?? DateTime.now().toUtc()).toUtc().difference(
      observed.toUtc(),
    );
    return !age.isNegative && age <= maxAge;
  }

  bool isAgentHealthFresh({
    DateTime? now,
    Duration maxAge = const Duration(minutes: 5),
  }) {
    final observed = agentObservedAt;
    if (observed == null) return false;
    final age = (now ?? DateTime.now().toUtc()).toUtc().difference(
      observed.toUtc(),
    );
    return !age.isNegative && age <= maxAge;
  }

  bool isRankable({DateTime? now}) {
    return enabled &&
        publicationStatus == 'published' &&
        operationalStatus == 'online' &&
        recommendationEligible &&
        isHealthFresh(now: now) &&
        _validNonNegative(latencyMs) &&
        _validPercentage(packetLossPercent) &&
        _validNonNegative(jitterMs);
  }

  static GatewayCatalogueEntry? fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    String? requiredString(String key) {
      final value = data[key];
      if (value is! String || value.trim().isEmpty) return null;
      return value.trim();
    }

    final endpointId = requiredString('endpointId');
    final gatewayId = requiredString('gatewayId');
    final displayName = requiredString('displayName');
    final city = requiredString('city');
    final region = requiredString('region');
    final country = requiredString('country');
    final countryCode = requiredString('countryCode');
    final protocol = requiredString('protocol');
    final publicationStatus = requiredString('publicationStatus');
    final operationalStatus = requiredString('operationalStatus');
    final clientProfileId = requiredString('clientProfileId');

    if (endpointId == null ||
        endpointId != document.id ||
        gatewayId == null ||
        displayName == null ||
        city == null ||
        region == null ||
        country == null ||
        countryCode == null ||
        protocol == null ||
        publicationStatus == null ||
        publicationStatus != 'published' ||
        operationalStatus == null ||
        clientProfileId == null ||
        data['enabled'] != true) {
      return null;
    }

    // Firestore contains health metadata only. The local app catalogue remains
    // authoritative for the three allowed VPN gateways and their profile map.
    // Stale test endpoints and ambiguous profile mappings are ignored.
    final localGateway = DeGlitchServerCatalogue.byGatewayId(gatewayId);
    final endpointHost = requiredString('endpointHost');
    final endpointPortValue = data['endpointPort'];
    if (localGateway == null ||
        localGateway.endpointId != endpointId ||
        localGateway.id != clientProfileId ||
        endpointHost != localGateway.endpointHost ||
        endpointPortValue is! int ||
        endpointPortValue != localGateway.endpointPort) {
      return null;
    }

    final healthTimeValue = data['healthObservedAt'];
    final updatedTimeValue = data['updatedAt'];
    final agentTimeValue = data['agentObservedAt'];

    return GatewayCatalogueEntry(
      endpointId: endpointId,
      gatewayId: gatewayId,
      displayName: displayName,
      city: city,
      region: region,
      country: country,
      countryCode: countryCode,
      protocol: protocol,
      enabled: true,
      publicationStatus: publicationStatus,
      operationalStatus: operationalStatus,
      recommendationEligible: data['recommendationEligible'] == true,
      clientProfileId: _optionalString(data['clientProfileId']),
      endpointHost: _optionalString(data['endpointHost']),
      endpointPort: endpointPortValue is int ? endpointPortValue : null,
      expectedEgressIpv4s: _stringList(data['expectedEgressIpv4s']),
      expectedEgressIpv6s: _stringList(data['expectedEgressIpv6s']),
      healthObservedAt: _dateTime(healthTimeValue),
      latencyMs: _optionalDouble(data['latencyMs']),
      packetLossPercent: _optionalDouble(data['packetLossPercent']),
      jitterMs: _optionalDouble(data['jitterMs']),
      throughputMbps: _optionalDouble(data['throughputMbps']),
      updatedAt: _dateTime(updatedTimeValue),
      agentObservedAt: _dateTime(agentTimeValue),
      agentVersion: _optionalString(data['agentVersion']),
      cpuPercent: _optionalDouble(data['cpuPercent']),
      memoryPercent: _optionalDouble(data['memoryPercent']),
      inboundMbps: _optionalDouble(data['inboundMbps']),
      outboundMbps: _optionalDouble(data['outboundMbps']),
      activeTunnelCount: _optionalInt(data['activeTunnelCount']),
      capacityState: _optionalString(data['capacityState']),
    );
  }

  static List<String> _stringList(Object? value) {
    if (value is! List) return const [];
    return List.unmodifiable(
      value
          .whereType<String>()
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toSet(),
    );
  }

  static int? _optionalInt(Object? value) =>
      value is int && value >= 0 ? value : null;

  static String? _optionalString(Object? value) {
    if (value is! String || value.trim().isEmpty) return null;
    return value.trim();
  }

  static double? _optionalDouble(Object? value) {
    if (value is! num) return null;
    final number = value.toDouble();
    return number.isFinite ? number : null;
  }

  static DateTime? _dateTime(Object? value) {
    if (value is Timestamp) return value.toDate().toUtc();
    if (value is DateTime) return value.toUtc();
    return null;
  }

  static bool _validNonNegative(double? value) =>
      value != null && value.isFinite && value >= 0;

  static bool _validPercentage(double? value) =>
      value != null && value.isFinite && value >= 0 && value <= 100;
}

class GatewayCatalogueSnapshot {
  GatewayCatalogueSnapshot({required List<GatewayCatalogueEntry> endpoints})
    : endpoints = List.unmodifiable(endpoints);

  final List<GatewayCatalogueEntry> endpoints;

  /// Counts unique gateway IDs, not endpoints or client profiles.
  int get independentGatewayCount =>
      endpoints.map((entry) => entry.gatewayId).toSet().length;

  /// Counts unique gateways with at least one fresh, comparable endpoint.
  int get rankableGatewayCount => endpoints
      .where((entry) => entry.isRankable())
      .map((entry) => entry.gatewayId)
      .toSet()
      .length;

  GatewayCatalogueEntry? get soleGateway =>
      independentGatewayCount == 1 ? endpoints.first : null;
}

/// Reads the centrally managed, non-secret endpoint catalogue from Firestore.
/// Client applications can read published records but cannot alter them.
class GatewayCatalogueService {
  GatewayCatalogueService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  static const String collectionName = 'gateway_catalogue';
  static const int maxCatalogueDocuments = 100;

  Future<GatewayCatalogueSnapshot> loadPublished() async {
    final query = await _firestore
        .collection(collectionName)
        .where('enabled', isEqualTo: true)
        .where('publicationStatus', isEqualTo: 'published')
        .limit(maxCatalogueDocuments)
        .get();

    final entries = <GatewayCatalogueEntry>[];
    for (final document in query.docs) {
      final entry = GatewayCatalogueEntry.fromDocument(document);
      if (entry != null) entries.add(entry);
    }

    return GatewayCatalogueSnapshot(endpoints: entries);
  }

  /// Streams published gateway health as soon as the backend updates it.
  ///
  /// This is the source used by browser dashboards: a browser cannot read
  /// the device's OS-level WireGuard counters, but it can display current
  /// server-side observations published to the gateway catalogue.
  Stream<GatewayCatalogueSnapshot> watchPublished() {
    return _firestore
        .collection(collectionName)
        .where('enabled', isEqualTo: true)
        .where('publicationStatus', isEqualTo: 'published')
        .limit(maxCatalogueDocuments)
        .snapshots()
        .map((query) {
          final entries = <GatewayCatalogueEntry>[];
          for (final document in query.docs) {
            final entry = GatewayCatalogueEntry.fromDocument(document);
            if (entry != null) entries.add(entry);
          }
          return GatewayCatalogueSnapshot(endpoints: entries);
        });
  }
}
