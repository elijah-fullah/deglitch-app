import 'dart:async';
import 'package:de_glitch/services/wireguard_service.dart';
import 'package:flutter_wireguard/flutter_wireguard.dart' as wg;
import 'android_network_probe_service.dart';
import 'connectivity_preferences_service.dart';
import 'connectivity_recommendation_service.dart';
import 'gateway_catalogue_service.dart';

class ConnectivityAdvisorResult {
  const ConnectivityAdvisorResult({
    required this.recommendation,
    required this.tunnelUp,
    required this.activeProfileId,
    required this.measurementWarnings,
    required this.gatewayCatalogue,
    required this.adaptiveRecommendationsEnabled,
    required this.egressVerification,
  });

  final ConnectivityRecommendation recommendation;
  final bool tunnelUp;
  final String? activeProfileId;
  final List<String> measurementWarnings;
  final GatewayCatalogueSnapshot? gatewayCatalogue;
  final bool adaptiveRecommendationsEnabled;
  final String egressVerification;

  GatewayCatalogueEntry? get activeGateway {
    final profileId = activeProfileId;
    if (profileId == null || profileId.isEmpty) return null;
    for (final entry in gatewayCatalogue?.endpoints ?? const <GatewayCatalogueEntry>[]) {
      if (entry.clientProfileId == profileId) return entry;
    }
    return null;
  }

  /// A short, non-technical answer for the chat. Detailed evidence remains
  /// available through [toReport] for a future optional 'Why?' action.
  String toUserMessage(String question) {
    final q = question.toLowerCase();
    final asksForServer = q.contains('server') || q.contains('location');
    final recommendation = this.recommendation;
    final catalogue = gatewayCatalogue;

    if (!tunnelUp) {
      return 'Your VPN is disconnected. Reconnect to DēGlitch, then try again.';
    }

    if (asksForServer) {
      if (catalogue == null) {
        return 'I can’t check the available server locations right now. Please try again shortly.';
      }
      if (catalogue.independentGatewayCount == 0) {
        return 'There are no available server locations in the directory right now. Please try again later.';
      }
      if (catalogue.independentGatewayCount == 1) {
        final current = catalogue.soleGateway;
        final location = current?.displayName ?? 'your current location';
        if (egressVerification == 'mismatch') {
          return 'Your VPN is connected, but its public address doesn’t match the current $location server record. I can’t confirm the server location yet.';
        }
        if (egressVerification == 'unavailable' ||
            egressVerification == 'expected_ipv4_not_configured' ||
            egressVerification == 'active_profile_unavailable' ||
            egressVerification == 'active_profile_endpoint_mapping_required' ||
            egressVerification == 'ambiguous_active_profile_mapping') {
          return '$location is the only location currently listed, but I couldn’t verify your connection location just now. You can stay connected and try again later.';
        }
        return 'Your current connection uses $location, the only location currently listed in DēGlitch. I can’t compare it with other locations yet, so you can stay connected for now.';
      }
      if (catalogue.rankableGatewayCount < 2) {
        final current = activeGateway;
        if (current != null && egressVerification == 'mismatch') {
          return 'Your VPN is connected, but its public address does not match the registered ${current.displayName} gateway. Please check this connection before relying on its location.';
        }
        if (current != null && egressVerification == 'verified') {
          return 'Your current connection uses ${current.displayName}. I don’t yet have enough fresh performance information to compare all the locations reliably, so keep this connection for now.';
        }
        if (current != null) {
          return 'Your active profile maps to ${current.displayName}, but I could not verify its public IPv4 egress or compare current performance. Keep your current connection for now.';
        }
        return 'I can see multiple server locations, but I don’t have enough up-to-date performance information to choose the best one. Keep your current connection for now.';
      }
      return 'Multiple server locations are available. A reliable comparison is not ready yet, so I recommend keeping your current connection for now.';
    }

    if (egressVerification == 'mismatch') {
      return 'Your VPN is connected, but its public address doesn’t match the current server record. Please check your connection before relying on this location.';
    }

    if (recommendation.condition == 'REACHABILITY_ISSUE_OBSERVED') {
      return 'One of the connection checks failed. Check your internet connection and try again. If the problem continues, open Diagnostics.';
    }

    if (recommendation.condition == 'STALE_OBSERVATION' ||
        recommendation.condition == 'INSUFFICIENT_DATA') {
      return 'I couldn’t check your connection properly just now. Please run the check again.';
    }

    final asksForSettings =
        q.contains('setting') ||
        q.contains('configure') ||
        q.contains('configuration') ||
        q.contains('what should i use');
    final asksAboutSlow =
        q.contains('slow') || q.contains('lag') || q.contains('latency');

    if (asksAboutSlow) {
      return 'Your internet is reachable, but I couldn’t identify what is causing the slowdown. A deeper server performance check is still needed.';
    }

    if (asksForSettings) {
      if (!adaptiveRecommendationsEnabled) {
        return 'Personalized suggestions are turned off. You can turn them on in Activity Preferences.';
      }
      switch (recommendation.activity) {
        case 'Video Call':
          return 'For video calls, keep Video Call selected and leave stability enabled. Your saved settings already match this.';
        case 'Gaming':
          return 'For gaming, keep Gaming selected and prioritize low latency. Your saved settings already reflect that preference.';
        case 'Streaming':
          return 'For streaming, keep Streaming selected and prioritize a steady connection. Your saved settings already reflect that preference.';
        case 'Studying':
          return 'For studying, keep Studying selected and use your stable-connection preference. Your saved settings are ready.';
        case 'Development':
          return 'For development, keep Development selected and prioritize a reliable connection. Your saved settings are ready.';
        case 'Browsing':
          return 'For everyday browsing, keep Browsing selected. Your balanced settings are ready.';
        case 'Travel':
          return 'For travel, keep Travel selected and prioritize stability. Your saved settings are ready.';
      }
    }

    switch (recommendation.condition) {
      case 'TESTED_PROBES_SUCCEEDED':
        switch (recommendation.activity) {
          case 'Video Call':
            return 'Your connection is working right now. I can’t fully confirm call quality yet, so keep your Video Call settings enabled.';
          case 'Gaming':
            return 'Your connection is working right now. I can’t confirm gaming responsiveness yet, so keep your Gaming settings enabled.';
          case 'Streaming':
            return 'Your connection is working right now. I haven’t checked streaming speed, so keep your current settings for now.';
          default:
            return 'Your connection is working right now. Keep your current settings and let me know if you notice interruptions.';
        }
      default:
        return 'Your connection check is complete. Keep your current settings for now.';
    }
  }

  String toReport() {
    final buffer = StringBuffer(recommendation.toReport())
      ..writeln()
      ..writeln('OBSERVATION CONTEXT')
      ..writeln('VPN tunnel: ${tunnelUp ? 'UP' : 'DOWN'}')
      ..writeln('Active client profile: ${activeProfileId ?? 'Not recorded'}')
      ..writeln('Gateway egress verification: $egressVerification')
      ..writeln()
      ..writeln(
        'Egress verification checks the public IPv4 address returned by the diagnostic HTTPS request only; it does not prove every probe used identical routing.',
      )
      ..writeln()
      ..writeln('MEASUREMENT METHOD')
      ..writeln(
        'One user-requested foreground Android diagnostic window. '
        'Measurements are not saved or uploaded by this recommendation service.',
      );

    if (measurementWarnings.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('OBSERVATION WARNINGS');
      for (final warning in measurementWarnings) {
        buffer.writeln('• $warning');
      }
    }

    return buffer.toString();
  }
}

/// Produces an on-demand, local M0 recommendation from the signed-in user's
/// saved preferences and one genuine Android probe window.
///
/// This service does not upload telemetry, start background monitoring,
/// change VPN state, select a profile, or invoke the forecasting API.
class ConnectivityAdvisorService {
  ConnectivityAdvisorService({
    ConnectivityPreferencesService? preferencesService,
    AndroidNetworkProbeService? networkProbe,
    ConnectivityRecommendationService? recommendationService,
    WireGuardService? wireGuardService,
    GatewayCatalogueService? gatewayCatalogueService,
    this.independentGatewayCountProvider,
  }) : _preferencesService =
           preferencesService ?? ConnectivityPreferencesService(),
       _networkProbe = networkProbe ?? AndroidNetworkProbeService(),
       _recommendationService =
           recommendationService ?? const ConnectivityRecommendationService(),
       _wireGuard = wireGuardService ?? WireGuardService.instance,
       _gatewayCatalogue = gatewayCatalogueService ?? GatewayCatalogueService();

  final ConnectivityPreferencesService _preferencesService;
  final AndroidNetworkProbeService _networkProbe;
  final ConnectivityRecommendationService _recommendationService;
  final WireGuardService _wireGuard;
  final GatewayCatalogueService _gatewayCatalogue;

  /// Optional fallback for tests or deployments that do not yet expose the
  /// Firestore gateway catalogue. Return distinct gateway IDs, never profiles.
  final Future<int?> Function()? independentGatewayCountProvider;

  Future<ConnectivityAdvisorResult> recommendCurrentConnection() async {
    // Preferences are private to the signed-in user and are read on demand.
    final preferences = await _preferencesService.load();

    // initialize() restores service metadata; it does not connect or switch
    // the VPN tunnel.
    await _wireGuard.initialize();

    final initialStatus = await _wireGuard.getStatus();
    final tunnelUp =
        initialStatus != null && initialStatus.state == wg.TunnelState.up;
    final initialProfileId = _wireGuard.activeServerIdNotifier.value;
    final gatewayCatalogue = await _loadGatewayCatalogue();
    final gatewayCount = gatewayCatalogue != null
        ? gatewayCatalogue.independentGatewayCount
        : await _readIndependentGatewayCount();

    if (!tunnelUp) {
      final recommendation = _recommendationService.recommend(
        preferences: preferences,
        context: ConnectivityRecommendationContext(
          tunnelUp: false,
          independentGatewayCount: gatewayCount,
        ),
      );

      return ConnectivityAdvisorResult(
        recommendation: recommendation,
        tunnelUp: false,
        activeProfileId: initialProfileId,
        measurementWarnings: const [],
        gatewayCatalogue: gatewayCatalogue,
        adaptiveRecommendationsEnabled: preferences.adaptiveRecommendations,
        egressVerification: 'not_checked_tunnel_down',
      );
    }

    var tunnelDownEventObserved = false;
    var statusStreamError = false;

    final statusSubscription = _wireGuard.statusStream.listen(
      (event) {
        if (event.name == WireGuardService.tunnelName &&
            event.state != wg.TunnelState.up) {
          tunnelDownEventObserved = true;
        }
      },
      onError: (Object error) {
        statusStreamError = true;
      },
    );

    try {
      // These probes run only because the user explicitly asked for advice.
      // They are foreground measurements and are not persisted or uploaded.
      final egressFuture = _networkProbe
          .checkPublicEgress()
          .then<AndroidPublicEgressCheck?>((value) => value)
          .catchError((Object _) => null);
      final windowFuture = _networkProbe.collectWindow();
      final window = await windowFuture;
      final egressCheck = await egressFuture;
      final egressVerification = _verifyRegisteredEgress(
        gatewayCatalogue,
        egressCheck?.ipv4,
        initialProfileId,
      );

      final finalStatus = await _wireGuard.getStatus();
      final finalProfileId = _wireGuard.activeServerIdNotifier.value;

      if (tunnelDownEventObserved ||
          finalStatus == null ||
          finalStatus.state != wg.TunnelState.up) {
        throw StateError(
          'The VPN tunnel changed state during the recommendation check. '
          'Run the check again after reconnecting.',
        );
      }

      if (initialProfileId != finalProfileId) {
        throw StateError(
          'The active VPN profile changed during the recommendation check. '
          'Run the check again with a stable profile.',
        );
      }

      final recommendation = _recommendationService.recommend(
        preferences: preferences,
        context: ConnectivityRecommendationContext(
          tunnelUp: true,
          dnsQueriesSent: window.dnsQueriesSent,
          dnsQueriesSucceeded: window.dnsQueriesSucceeded,
          dnsMeanResponseMs: window.features.dnsRttMeanMs,
          tcpConnected: window.tcpConnected,
          tcpConnectMs: window.tcpConnectMs,
          httpsStatusCode: window.httpsStatusCode,
          httpsResponseMs: window.httpsTotalMs,
          httpsProbeAttempted: true,
          observedAtUtc: window.completedAtUtc,
          independentGatewayCount: gatewayCount,
        ),
      );

      return ConnectivityAdvisorResult(
        recommendation: recommendation,
        tunnelUp: true,
        activeProfileId: initialProfileId,
        measurementWarnings: List.unmodifiable([
          ...window.warnings,
          if (statusStreamError)
            'Native DēGlitch connection status stream reported an error.',
        ]),
        gatewayCatalogue: gatewayCatalogue,
        adaptiveRecommendationsEnabled: preferences.adaptiveRecommendations,
        egressVerification: egressVerification,
      );
    } finally {
      await statusSubscription.cancel();
    }
  }

  String _verifyRegisteredEgress(
    GatewayCatalogueSnapshot? catalogue,
    String? observedIpv4,
    String? activeProfileId,
  ) {
    if (catalogue == null) return 'catalogue_unavailable';
    if (activeProfileId == null || activeProfileId.isEmpty) {
      return 'active_profile_unavailable';
    }

    final matches = catalogue.endpoints
        .where((entry) => entry.clientProfileId == activeProfileId)
        .toList();
    if (matches.isEmpty) return 'active_profile_endpoint_mapping_required';
    if (matches.length > 1) return 'ambiguous_active_profile_mapping';

    final expectedAddresses = matches.single.expectedEgressIpv4s;
    if (expectedAddresses.isEmpty) return 'expected_ipv4_not_configured';
    if (observedIpv4 == null || observedIpv4.isEmpty) return 'unavailable';
    return expectedAddresses.contains(observedIpv4) ? 'verified' : 'mismatch';
  }

  Future<GatewayCatalogueSnapshot?> _loadGatewayCatalogue() async {
    try {
      return await _gatewayCatalogue.loadPublished();
    } catch (_) {
      // Registry unavailability must not block local connection advice.
      return null;
    }
  }

  Future<int?> _readIndependentGatewayCount() async {
    final provider = independentGatewayCountProvider;
    if (provider == null) return null;

    final count = await provider();
    if (count == null || count < 0) return null;
    return count;
  }
}
