import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'ai_endpoint_config_service.dart';
import 'android_network_probe_service.dart';
import 'activity_aware_diagnostics_service.dart';
import 'assistant_command_service.dart';
import 'connectivity_preferences_service.dart';
import 'gateway_catalogue_service.dart';
import 'wireguard_service.dart';
import '../model/de_glitch_server.dart';
import 'package:flutter_wireguard/flutter_wireguard.dart' as wg;

/// Authenticated, cloud-backed DēGlitch assistant client.
///
/// The endpoint is read from Firestore for every request so operators can
/// change the API host without publishing a new mobile build. The request
/// includes only measurements actually collected on this device.
class AiAssistantService {
  AiAssistantService({
    AiEndpointConfigService? endpointConfig,
    FirebaseAuth? firebaseAuth,
    AndroidNetworkProbeService? networkProbe,
    ActivityAwareDiagnosticsService? activityDiagnostics,
    ConnectivityPreferencesService? preferencesService,
    WireGuardService? wireGuardService,
    http.Client Function()? httpClientFactory,
  }) : _endpointConfig = endpointConfig ?? AiEndpointConfigService(),
       _auth = firebaseAuth ?? FirebaseAuth.instance,
       _activityDiagnostics =
           activityDiagnostics ??
           ActivityAwareDiagnosticsService(
             baseProbe:
                 networkProbe ??
                 AndroidNetworkProbeService(
                   dnsCount: 2,
                   timeout: const Duration(seconds: 3),
                 ),
           ),
       _preferences = preferencesService ?? ConnectivityPreferencesService(),
       _wireGuard = wireGuardService ?? WireGuardService.instance,
       _httpClientFactory = httpClientFactory ?? http.Client.new;

  static final AiAssistantService instance = AiAssistantService();

  final AiEndpointConfigService _endpointConfig;
  final FirebaseAuth _auth;
  final ActivityAwareDiagnosticsService _activityDiagnostics;
  final ConnectivityPreferencesService _preferences;
  final WireGuardService _wireGuard;
  final http.Client Function() _httpClientFactory;

  /// Kept open between messages so each one skips the connection set-up.
  late final http.Client _client = _httpClientFactory();

  Uri? _endpoint;
  DateTime? _endpointReadAt;
  GatewayCatalogueSnapshot? _catalogue;
  DateTime? _catalogueReadAt;

  static bool _fresh(DateTime? readAt, Duration limit) =>
      readAt != null && DateTime.now().difference(readAt) < limit;

  /// The address rarely changes. It is read again after ten minutes, or after
  /// a failed request, instead of before every message.
  Future<Uri> _loadEndpoint() async {
    final cached = _endpoint;
    if (cached != null && _fresh(_endpointReadAt, const Duration(minutes: 10))) {
      return cached;
    }
    final uri = await _endpointConfig.loadForecastApiBaseUri();
    _endpoint = uri;
    _endpointReadAt = DateTime.now();
    return uri;
  }

  Future<GatewayCatalogueSnapshot> _loadCatalogue() async {
    final cached = _catalogue;
    if (cached != null && _fresh(_catalogueReadAt, const Duration(seconds: 30))) {
      return cached;
    }
    final value = await GatewayCatalogueService().loadPublished();
    _catalogue = value;
    _catalogueReadAt = DateTime.now();
    return value;
  }

  static const Duration _requestTimeout = Duration(seconds: 45);

  Future<String> sendMessage(String message) async {
    final cleanMessage = message.trim();
    if (cleanMessage.isEmpty) {
      throw const AiAssistantException('Please enter a message.');
    }
    if (cleanMessage.length > 2000) {
      throw const AiAssistantException(
        'Your message is too long. Please keep it under 2,000 characters.',
      );
    }

    final user = _auth.currentUser;
    if (user == null) {
      throw const AiAssistantException(
        'Your session has expired. Sign in again to use DēGlitch Assistant.',
      );
    }

    // "Connect to London" is carried out on this device, straight away.
    final commandReply = await AssistantCommandService.instance.tryHandle(
      cleanMessage,
    );
    if (commandReply != null) return commandReply;

    // These three do not depend on each other, so run them side by side.
    final contextFuture = _collectContext(
      includeDiagnostics: _requiresConnectivityDiagnostics(cleanMessage),
    );
    final endpointFuture = _loadEndpoint();
    // Avoids an unhandled error if sign-in fails first; both are awaited below.
    contextFuture.ignore();
    endpointFuture.ignore();

    final String? idToken;
    try {
      idToken = await user.getIdToken();
    } on FirebaseAuthException catch (error) {
      throw AiAssistantException(
        'Firebase authentication failed: ${error.message ?? error.code}',
      );
    }

    if (idToken == null || idToken.trim().isEmpty) {
      throw const AiAssistantException(
        'A valid Firebase sign-in token could not be obtained.',
      );
    }

    final baseUri = await endpointFuture;
    final context = await contextFuture;
    final payload = <String, Object?>{
      'message': cleanMessage,
      'network': context.network,
      'vpn': context.vpn,
      'gateway': context.gateway,
      'activity': context.activity,
      'telemetry_history': const <Map<String, Object?>>[],
    };

    try {
      final response = await _client
          .post(
            baseUri.resolve('/v1/ai/assistant'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json; charset=utf-8',
              'Authorization': 'Bearer $idToken',
            },
            body: jsonEncode(payload),
          )
          .timeout(_requestTimeout);

      Map<String, dynamic> decoded;
      try {
        final parsed = jsonDecode(response.body);
        if (parsed is! Map<String, dynamic>) {
          throw const FormatException('Expected a JSON object.');
        }
        decoded = parsed;
      } on FormatException {
        throw const AiAssistantException(
          'The assistant API returned an unreadable response.',
        );
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final detail = decoded['detail'];
        if (response.statusCode == 401) {
          throw const AiAssistantException(
            'Your Firebase session was rejected. Sign in again and retry.',
          );
        }
        throw AiAssistantException(
          detail is String && detail.isNotEmpty
              ? detail
              : 'The assistant API returned HTTP ${response.statusCode}.',
        );
      }

      final answer = decoded['answer'];
      if (answer is! String || answer.trim().isEmpty) {
        throw const AiAssistantException(
          'The assistant API did not return an answer.',
        );
      }

      // Keep user-facing assistant language in DēGlitch's product terms.
      // The tunnel implementation is an internal detail, not a product label.
      return _tidyDecimals(
        answer.trim().replaceAll(
          RegExp(r'(?<![\w./-])WireGuard(?!\w|\.\w)', caseSensitive: false),
          'DēGlitch Secure Tunnel',
        ),
      );
    } on AiAssistantException {
      rethrow;
    } on http.ClientException {
      _endpoint = null;
      throw const AiAssistantException(
        'Could not reach the DēGlitch cloud assistant. Check your internet connection and retry.',
      );
    } on TimeoutException {
      _endpoint = null;
      throw const AiAssistantException(
        'The cloud assistant request timed out. Please try again.',
      );
    }
  }

  /// 229.69299999999998 -> 229.69. IP addresses and versions are left alone.
  static String _tidyDecimals(String text) => text.replaceAllMapped(
    RegExp(r'(?<![\d.])\d+\.\d{3,}(?!\.?\d)'),
    (match) => double.parse(match.group(0)!).toStringAsFixed(2),
  );

  bool _requiresConnectivityDiagnostics(String message) {
    final q = message.toLowerCase();
    return q.contains('analyse my current network') ||
        q.contains('analyze my current network') ||
        q.contains('analyse my connection') ||
        q.contains('analyze my connection') ||
        q.contains('analyse my internet') ||
        q.contains('analyze my internet') ||
        q.contains('run diagnostics') ||
        q.contains('run a diagnostic') ||
        q.contains('diagnose my connection') ||
        q.contains('check my connection') ||
        q.contains('test my connection') ||
        q.contains('test my internet') ||
        q.contains('connection quality') ||
        q.contains('current network connection') ||
        q.contains('why is my connection slow') ||
        q.contains('my gaming connection') ||
        q.contains('gaming performance') ||
        q.contains('video call quality') ||
        q.contains('streaming speed') ||
        q.contains('my connection is lagging') ||
        q.contains('my internet is slow');
  }

  Future<_AssistantContext> _collectContext({
    required bool includeDiagnostics,
  }) async {
    final network = <String, Object?>{};
    final vpn = <String, Object?>{};
    final gateway = <String, Object?>{};
    final activity = <String, Object?>{};
    String? profileIdForGatewayLookup;

    ConnectivityPreferences? savedPreferences;
    try {
      savedPreferences = await _preferences.loadCached();
      if (savedPreferences.activityWasDeclared) {
        activity['activity_type'] = _activityCode(savedPreferences.activity);
        activity['activity_source'] = 'user_declared';
      } else {
        activity['activity_source'] = 'not_selected';
      }
    } catch (_) {
      activity['activity_source'] = 'unavailable';
    }

    // Run the activity-specific test suite only when the user asks for a
    // connection assessment. Ordinary product/network questions do not
    // trigger bandwidth transfers or extra UDP probes.
    if (includeDiagnostics && kIsWeb) {
      network['diagnostic_status'] = 'not_available_in_browser';
      network['diagnostic_note'] =
          'Browser sessions cannot collect native device DNS, TCP, packet or tunnel measurements.';
    } else if (includeDiagnostics) {
      try {
        final selectedActivity = savedPreferences?.activityWasDeclared == true
            ? savedPreferences!.activity
            : 'unknown';
        final diagnostics = await _activityDiagnostics
            .collectForActivity(activity: selectedActivity)
            .timeout(const Duration(seconds: 65));
        network.addAll(diagnostics.toAssistantNetworkFields());
        network['diagnostic_status'] = 'completed';
        network['diagnostic_activity'] = selectedActivity;
        network['diagnostic_warnings_count'] = diagnostics.warnings.length;
      } catch (_) {
        network['diagnostic_status'] = 'unavailable';
      }
    } else {
      network['diagnostic_status'] = 'not_requested';
    }

    if (kIsWeb) {
      vpn['connected'] = null;
      vpn['status'] = 'native_vpn_status_not_available_in_browser';
    } else {
      try {
        await _wireGuard.initialize();
        final status = await _wireGuard.getStatus();
        final activeId = _wireGuard.activeServerIdNotifier.value;
        final selectedId = _wireGuard.selectedServerIdNotifier.value;
        final tunnelUp = status != null && status.state == wg.TunnelState.up;
        profileIdForGatewayLookup = tunnelUp ? activeId : selectedId;

        vpn['connected'] = status == null ? null : tunnelUp;
        vpn['protocol'] = 'DēGlitch Secure Tunnel';
        if (status != null) {
          vpn['received_bytes'] = status.rx;
          vpn['sent_bytes'] = status.tx;
        }

        if (activeId != null && activeId.isNotEmpty) {
          final activeServer = DeGlitchServerCatalogue.byId(activeId);
          vpn['gateway_id'] = activeServer.gatewayId;
          vpn['endpoint_id'] = activeServer.endpointId;
          vpn['profile_id'] = activeId;
          vpn['gateway_location'] = activeServer.city;
        }
      } catch (_) {
        // Do not invent a tunnel state when native VPN status is unavailable.
      }
    }

    // Join an endpoint to a local profile only through an explicit catalogue
    // mapping. A gatewayId is not assumed to be a WireGuard profile ID.
    if (!kIsWeb &&
        profileIdForGatewayLookup != null &&
        profileIdForGatewayLookup!.isNotEmpty) {
      try {
        final catalogue = await _loadCatalogue();
        GatewayCatalogueEntry? matched;
        for (final entry in catalogue.endpoints) {
          if (entry.clientProfileId == profileIdForGatewayLookup) {
            matched = entry;
            break;
          }
        }

        if (matched == null) {
          gateway['source_status'] = 'no_explicit_profile_mapping';
        } else {
          final qualityFresh = matched.isHealthFresh();
          final agentFresh = matched.isAgentHealthFresh();
          gateway.addAll(<String, Object?>{
            'endpoint_id': matched.endpointId,
            'gateway_id': matched.gatewayId,
            'name': matched.displayName,
            'city': matched.city,
            'region': matched.region,
            'country': matched.country,
            'country_code': matched.countryCode,
            'protocol': 'DēGlitch Secure Tunnel',
            'operational_status': matched.operationalStatus,
            'recommendation_eligible': matched.recommendationEligible,
            'relationship_state': _wireGuard.activeServerIdNotifier.value ==
                    profileIdForGatewayLookup
                ? 'active_profile'
                : 'selected_profile_not_confirmed_active',
            'health_status': qualityFresh ? 'fresh' : 'stale_or_unavailable',
            'health_observed_at_utc':
                matched.healthObservedAt?.toIso8601String(),
            if (qualityFresh && matched.latencyMs != null)
              'latency_ms': matched.latencyMs,
            if (qualityFresh && matched.packetLossPercent != null)
              'packet_loss_pct': matched.packetLossPercent,
            if (qualityFresh && matched.jitterMs != null)
              'jitter_ms': matched.jitterMs,
            if (qualityFresh && matched.throughputMbps != null)
              'throughput_mbps': matched.throughputMbps,
            'agent_health_status': agentFresh
                ? 'fresh'
                : 'stale_or_unavailable',
            'agent_observed_at_utc':
                matched.agentObservedAt?.toIso8601String(),
            if (agentFresh && matched.agentVersion != null)
              'agent_version': matched.agentVersion,
            if (agentFresh && matched.cpuPercent != null)
              'cpu_percent': matched.cpuPercent,
            if (agentFresh && matched.memoryPercent != null)
              'memory_percent': matched.memoryPercent,
            if (agentFresh && matched.inboundMbps != null)
              'inbound_mbps': matched.inboundMbps,
            if (agentFresh && matched.outboundMbps != null)
              'outbound_mbps': matched.outboundMbps,
            if (agentFresh && matched.activeTunnelCount != null)
              'active_tunnel_count': matched.activeTunnelCount,
            if (agentFresh && matched.capacityState != null)
              'capacity_state': matched.capacityState,
          });
        }
      } catch (_) {
        gateway['source_status'] = 'catalogue_unavailable';
      }
    } else if (kIsWeb) {
      gateway['source_status'] = 'native_profile_mapping_unavailable_in_browser';
    } else {
      gateway['source_status'] = 'no_profile_selected';
    }

    return _AssistantContext(
      network: network,
      vpn: vpn,
      gateway: gateway,
      activity: activity,
    );
  }

  String _activityCode(String activity) {
    return switch (activity) {
      'Gaming' => 'Gaming',
      'Video Call' => 'Video Calls',
      'Streaming' => 'Streaming',
      'Studying' => 'Studying',
      'Development' => 'Development',
      'Browsing' => 'Browsing',
      'Travel' => 'Travel',
      _ => 'unknown',
    };
  }
}

class _AssistantContext {
  const _AssistantContext({
    required this.network,
    required this.vpn,
    required this.gateway,
    required this.activity,
  });

  final Map<String, Object?> network;
  final Map<String, Object?> vpn;
  final Map<String, Object?> gateway;
  final Map<String, Object?> activity;
}

class AiAssistantException implements Exception {
  const AiAssistantException(this.message);

  final String message;

  @override
  String toString() => 'AiAssistantException: $message';
}
