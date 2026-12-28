

import 'connectivity_preferences_service.dart';

/// Inputs from one genuine Android observation window.
///
/// Null values mean that a measurement was unavailable. The HTTPS attempted
/// flag distinguishes a failed request from a probe that was never run.
class ConnectivityRecommendationContext {
  const ConnectivityRecommendationContext({
    this.tunnelUp,
    this.dnsQueriesSent = 0,
    this.dnsQueriesSucceeded = 0,
    this.dnsMeanResponseMs,
    this.tcpConnected,
    this.tcpConnectMs,
    this.httpsStatusCode,
    this.httpsResponseMs,
    this.observedAtUtc,
    this.independentGatewayCount,
    this.httpsProbeAttempted = false,
  });

  final bool? tunnelUp;

  final int dnsQueriesSent;
  final int dnsQueriesSucceeded;
  final double? dnsMeanResponseMs;

  final bool? tcpConnected;
  final double? tcpConnectMs;

  final int? httpsStatusCode;
  final double? httpsResponseMs;
  final bool httpsProbeAttempted;

  /// Timestamp of the completed observation window, preferably in UTC.
  final DateTime? observedAtUtc;

  /// Number of genuinely distinct, eligible gateways in the catalogue.
  /// Multiple client profiles on the same gateway count as one gateway.
  final int? independentGatewayCount;
}

class ConnectivityRecommendation {
  const ConnectivityRecommendation({
    required this.engineVersion,
    required this.activity,
    required this.priorityStrategy,
    required this.condition,
    required this.summary,
    required this.recommendations,
    required this.reasonCodes,
    required this.evidence,
    required this.missingEvidence,
    required this.serverRankingStatus,
    required this.backgroundChecksEnabled,
  });

  final String engineVersion;
  final String activity;
  final String priorityStrategy;
  final String condition;
  final String summary;
  final List<String> recommendations;
  final List<String> reasonCodes;
  final List<String> evidence;
  final List<String> missingEvidence;
  final String serverRankingStatus;
  final bool backgroundChecksEnabled;

  String toReport() {
    final buffer = StringBuffer()
      ..writeln('DĒGLITCH CONNECTIVITY RECOMMENDATION')
      ..writeln()
      ..writeln('Engine: $engineVersion')
      ..writeln('Activity profile: $activity')
      ..writeln('Priority strategy: $priorityStrategy')
      ..writeln('Observed condition: $condition')
      ..writeln()
      ..writeln(summary)
      ..writeln()
      ..writeln('RECOMMENDATIONS');

    for (final item in recommendations) {
      buffer.writeln('• $item');
    }

    buffer
      ..writeln()
      ..writeln('SUPPORTING EVIDENCE');

    if (evidence.isEmpty) {
      buffer.writeln('No usable measurements were supplied.');
    } else {
      for (final item in evidence) {
        buffer.writeln('• $item');
      }
    }

    buffer
      ..writeln()
      ..writeln('MISSING PERFORMANCE EVIDENCE');

    if (missingEvidence.isEmpty) {
      buffer.writeln('No additional evidence gaps were identified.');
    } else {
      for (final item in missingEvidence) {
        buffer.writeln('• $item');
      }
    }

    buffer
      ..writeln()
      ..writeln('SERVER RANKING')
      ..writeln(serverRankingStatus)
      ..writeln()
      ..writeln('BACKGROUND CHECKS')
      ..writeln(
        backgroundChecksEnabled
            ? 'Enabled in preferences; no background schedule is activated by this recommendation.'
            : 'Disabled. Recommendations use on-demand measurements only.',
      )
      ..writeln()
      ..writeln('Reason codes: ${reasonCodes.join(', ')}');

    return buffer.toString();
  }
}

/// M0: versioned deterministic recommendation baseline.
///
/// This service is advisory only. It never changes VPN state, selects a
/// profile, starts background checks or uploads telemetry.
class ConnectivityRecommendationService {
  const ConnectivityRecommendationService();

  static const String engineVersion = 'M0_RULES_V1';
  static const Duration maximumObservationAge = Duration(minutes: 5);

  ConnectivityRecommendation recommend({
    required ConnectivityPreferences preferences,
    required ConnectivityRecommendationContext context,
  }) {
    final recommendations = <String>[];
    final reasonCodes = <String>[];
    final evidence = <String>[];
    final missingEvidence = <String>[];

    final activity = preferences.activity;
    final priorityStrategy = _priorityStrategy(preferences);

    // Validate probe metadata before treating it as usable evidence.
    final dnsValid =
        context.dnsQueriesSent > 0 &&
        context.dnsQueriesSucceeded >= 0 &&
        context.dnsQueriesSucceeded <= context.dnsQueriesSent;

    final dnsMetadataInvalid =
        context.dnsQueriesSent < 0 ||
        context.dnsQueriesSucceeded < 0 ||
        context.dnsQueriesSucceeded > context.dnsQueriesSent ||
        (context.dnsQueriesSent == 0 && context.dnsQueriesSucceeded != 0);

    final httpsAttempted =
        context.httpsProbeAttempted || context.httpsStatusCode != null;

    final probesAvailable =
        dnsValid || context.tcpConnected != null || httpsAttempted;

    final dnsHasFailures =
        dnsValid && context.dnsQueriesSucceeded < context.dnsQueriesSent;

    final tcpFailed = context.tcpConnected == false;

    final httpsUnavailable = httpsAttempted && context.httpsStatusCode == null;

    final httpsFailed =
        httpsAttempted &&
        context.httpsStatusCode != null &&
        context.httpsStatusCode != 204;

    final hasObservedFailure =
        dnsHasFailures || tcpFailed || httpsFailed || httpsUnavailable;

    // Freshness is evaluated against the observation-window completion time.
    // A future timestamp, missing timestamp or observation older than five
    // minutes cannot be treated as current connection evidence.
    final observationTime = context.observedAtUtc?.toUtc();
    final nowUtc = DateTime.now().toUtc();
    final observationAge = observationTime == null
        ? null
        : nowUtc.difference(observationTime);

    final observationFresh =
        probesAvailable &&
        observationAge != null &&
        !observationAge.isNegative &&
        observationAge <= maximumObservationAge;

    if (probesAvailable && !observationFresh) {
      reasonCodes.add(
        observationTime == null
            ? 'OBSERVATION_TIMESTAMP_MISSING'
            : 'OBSERVATION_STALE_OR_INVALID',
      );
      missingEvidence.add(
        'A fresh observation timestamp is required. Run diagnostics again.',
      );
    }

    if (dnsMetadataInvalid) {
      reasonCodes.add('DNS_MEASUREMENT_COUNTS_INVALID');
      missingEvidence.add(
        'DNS probe counts were inconsistent and were excluded from evidence.',
      );
    }

    if (context.tunnelUp == false) {
      reasonCodes.add('VPN_TUNNEL_NOT_UP');
      recommendations.add(
        'The native VPN tunnel is not up. Check the VPN connection in '
        'DēGlitch before evaluating the quality of the active VPN tunnel.',
      );
    } else if (context.tunnelUp == true) {
      reasonCodes.add('VPN_TUNNEL_REPORTED_UP');
    } else {
      missingEvidence.add(
        'A confirmed native VPN tunnel state was not supplied to M0.',
      );
    }

    if (probesAvailable) {
      if (dnsValid) {
        evidence.add(
          'DNS: ${context.dnsQueriesSucceeded}/${context.dnsQueriesSent} '
          'queries succeeded.',
        );

        if (_validMeasurement(context.dnsMeanResponseMs)) {
          evidence.add(
            'Mean DNS response: '
            '${context.dnsMeanResponseMs!.toStringAsFixed(2)} ms.',
          );
        }

        if (dnsHasFailures) {
          reasonCodes.add('DNS_PROBE_FAILURES_OBSERVED');
          recommendations.add(
            'Some DNS requests failed. Repeat the DNS diagnostic and check '
            'the current network and DNS reachability.',
          );
        } else {
          reasonCodes.add('DNS_PROBES_SUCCEEDED');
        }
      }

      if (context.tcpConnected != null) {
        if (context.tcpConnected!) {
          reasonCodes.add('TCP_CONNECTION_SUCCEEDED');

          if (_validMeasurement(context.tcpConnectMs)) {
            evidence.add(
              'TCP connection: '
              '${context.tcpConnectMs!.toStringAsFixed(2)} ms.',
            );
          }
        } else {
          reasonCodes.add('TCP_CONNECTION_FAILED');
          recommendations.add(
            'The TCP probe failed. Check general internet reachability and '
            'network restrictions before considering a VPN profile change.',
          );
        }
      }

      if (httpsAttempted) {
        if (context.httpsStatusCode == null) {
          reasonCodes.add('HTTPS_PROBE_UNAVAILABLE');
          recommendations.add(
            'The attempted HTTPS probe did not return a response. Repeat '
            'the diagnostic before drawing conclusions about reachability.',
          );
          missingEvidence.add(
            'An HTTP response and response time were not obtained.',
          );
        } else {
          evidence.add('HTTPS probe returned HTTP ${context.httpsStatusCode}.');

          if (_validMeasurement(context.httpsResponseMs)) {
            evidence.add(
              'HTTPS response time: '
              '${context.httpsResponseMs!.toStringAsFixed(2)} ms.',
            );
          }

          if (httpsFailed) {
            reasonCodes.add('HTTPS_EXPECTED_RESPONSE_NOT_RECEIVED');
            recommendations.add(
              'The HTTPS probe did not return the expected HTTP 204 response. '
              'Repeat the diagnostic and investigate reachability.',
            );
          } else {
            reasonCodes.add('HTTPS_204_SUCCEEDED');
          }
        }
      }
    } else {
      reasonCodes.add('NO_LIVE_PROBE_EVIDENCE');
      recommendations.add(
        'Run an on-demand connection diagnostic before making a '
        'connectivity recommendation.',
      );
    }

    // The status precedence is deliberate: a down tunnel takes priority,
    // followed by absent or stale evidence, then probe failures and success.
    final String condition;
    if (context.tunnelUp == false) {
      condition = 'VPN_TUNNEL_NOT_UP';
    } else if (!probesAvailable) {
      condition = 'INSUFFICIENT_DATA';
    } else if (!observationFresh) {
      condition = 'STALE_OBSERVATION';
    } else if (hasObservedFailure) {
      condition = 'REACHABILITY_ISSUE_OBSERVED';
    } else {
      condition = 'TESTED_PROBES_SUCCEEDED';
    }

    if (condition == 'TESTED_PROBES_SUCCEEDED' && context.tunnelUp == true) {
      recommendations.add(
        'The tested DNS, TCP and HTTPS checks do not show an immediate '
        'reachability failure. Keep the current profile for now; these checks '
        'alone do not establish overall connection quality.',
      );
      reasonCodes.add('NO_FAILURE_IN_TESTED_PROBES');
    }

    // Activity-specific guidance is provided only when the user has enabled
    // adaptive recommendations. General diagnostic findings remain available.
    if (preferences.adaptiveRecommendations) {
      _addActivityGuidance(
        activity: activity,
        preferences: preferences,
        recommendations: recommendations,
        missingEvidence: missingEvidence,
        reasonCodes: reasonCodes,
      );
    } else {
      reasonCodes.add('ADAPTIVE_RECOMMENDATIONS_DISABLED');
      recommendations.add(
        'Personalized activity recommendations are disabled. General '
        'diagnostic findings remain available.',
      );
    }

    // Gateway ranking must use independent gateways, not client profiles.
    final gatewayCount = context.independentGatewayCount;

    if (gatewayCount == null) {
      reasonCodes.add('ENDPOINT_CATALOGUE_NOT_SUPPLIED');
      missingEvidence.add(
        'The independent gateway catalogue and candidate-specific health '
        'data were not supplied.',
      );
    } else if (gatewayCount < 1) {
      reasonCodes.add('NO_ELIGIBLE_GATEWAYS');
      missingEvidence.add('No eligible independent gateway was supplied.');
    } else if (gatewayCount == 1) {
      reasonCodes.add('INSUFFICIENT_INDEPENDENT_GATEWAYS');
      missingEvidence.add(
        'At least two independent, eligible gateways are required for '
        'a meaningful server comparison.',
      );
    } else {
      reasonCodes.add('COMPARABLE_GATEWAY_METRICS_REQUIRED');
      missingEvidence.add(
        'Fresh, comparable health and capacity measurements are required '
        'for each independent gateway before ranking.',
      );
    }

    final summary = switch (condition) {
      'VPN_TUNNEL_NOT_UP' =>
        'The native VPN tunnel is not up. Reconnect before evaluating '
            'the quality of the active VPN connection.',
      'INSUFFICIENT_DATA' =>
        'There is not enough valid live probe evidence to assess reachability. '
            'The engine will not infer a connection condition.',
      'STALE_OBSERVATION' =>
        'The supplied measurements are missing a valid recent timestamp or '
            'are older than five minutes. Run diagnostics again before using '
            'them to assess current connection conditions.',
      'REACHABILITY_ISSUE_OBSERVED' =>
        'At least one attempted reachability probe failed or was unavailable. '
            'This is a diagnostic finding, not proof that the VPN gateway '
            'is responsible.',
      _ =>
        'The supplied probes succeeded. This confirms only the tested DNS, '
            'TCP and HTTPS paths; it does not certify gaming, video-call or '
            'streaming performance.',
    };

    return ConnectivityRecommendation(
      engineVersion: engineVersion,
      activity: activity,
      priorityStrategy: priorityStrategy,
      condition: condition,
      summary: summary,
      recommendations: List.unmodifiable(recommendations),
      reasonCodes: List.unmodifiable(reasonCodes.toSet().toList()),
      evidence: List.unmodifiable(evidence),
      missingEvidence: List.unmodifiable(missingEvidence),
      serverRankingStatus: _serverRankingStatus(gatewayCount),
      backgroundChecksEnabled: preferences.allowBackgroundChecks,
    );
  }

  String _serverRankingStatus(int? count) {
    if (count == null) {
      return 'NOT_ASSESSED: independent gateway count was not supplied.';
    }

    if (count < 1) {
      return 'NO_ELIGIBLE_GATEWAY: no eligible independent gateway was supplied.';
    }

    if (count == 1) {
      return 'NOT_RANKABLE: only one independent gateway is available. '
          'Multiple client profiles on that gateway are not separate servers.';
    }

    return 'NOT_RANKED: $count independent gateways were reported, but '
        'fresh, comparable candidate-specific health and capacity measurements '
        'are required before ranking.';
  }

  String _priorityStrategy(ConnectivityPreferences preferences) {
    if (preferences.preferLowLatency && preferences.preferStability) {
      return 'Low latency + stability';
    }

    if (preferences.preferLowLatency) {
      return 'Performance-oriented: low latency';
    }

    if (preferences.preferStability) {
      return 'Stability-oriented';
    }

    return 'Balanced: no priority override';
  }

  void _addActivityGuidance({
    required String activity,
    required ConnectivityPreferences preferences,
    required List<String> recommendations,
    required List<String> missingEvidence,
    required List<String> reasonCodes,
  }) {
    switch (activity) {
      case 'Gaming':
        reasonCodes.add('ACTIVITY_GAMING');

        if (preferences.preferLowLatency) {
          missingEvidence.add(
            'Gateway RTT distribution and jitter measured over a '
            'documented probe window.',
          );
        }

        if (preferences.preferStability) {
          missingEvidence.add(
            'Gateway packet-loss percentage and successful probe count.',
          );
        }

        recommendations.add(
          'For gaming, obtain gateway-specific RTT, jitter and packet-loss '
          'measurements before judging responsiveness or comparing gateways.',
        );
        break;

      case 'Video Call':
        reasonCodes.add('ACTIVITY_VIDEO_CALL');
        missingEvidence.add(
          'Gateway packet-loss and latency-variation measurements.',
        );
        recommendations.add(
          'For video calls, verify packet loss and connection consistency '
          'with gateway-level measurements. DNS success alone does not '
          'establish call stability.',
        );
        break;

      case 'Streaming':
        reasonCodes.add('ACTIVITY_STREAMING');
        missingEvidence.add(
          'A bounded, user-initiated download throughput measurement.',
        );
        recommendations.add(
          'For streaming, run a bounded throughput test before estimating '
          'whether the connection can sustain a chosen video quality.',
        );
        break;

      case 'Studying':
        reasonCodes.add('ACTIVITY_STUDYING');
        missingEvidence.add(
          'Gateway latency and packet-loss measurements over time.',
        );
        recommendations.add(
          'For studying, check sustained access and gateway responsiveness '
          'over more than one observation window.',
        );
        break;

      case 'Development':
        reasonCodes.add('ACTIVITY_DEVELOPMENT');
        missingEvidence.add(
          'Repeated observations of connection continuity and gateway '
          'latency variation.',
        );
        recommendations.add(
          'For development work, collect repeated connection observations '
          'before assessing sustained reliability.',
        );
        break;

      case 'Browsing':
        reasonCodes.add('ACTIVITY_BROWSING');
        missingEvidence.add(
          'Measured transfer volume or throughput for data-efficiency '
          'comparisons.',
        );
        recommendations.add(
          'For everyday browsing, retain the balanced preference and '
          'measure data usage before recommending data-saving changes.',
        );
        break;

      case 'Travel':
        reasonCodes.add('ACTIVITY_TRAVEL');
        missingEvidence.add(
          'Measurements across more than one network and independent gateway.',
        );
        recommendations.add(
          'For travel, reassess connectivity after a network change. '
          'This single observation cannot compare roaming environments.',
        );
        break;

      case 'Custom':
        reasonCodes.add('ACTIVITY_CUSTOM');
        recommendations.add(
          'This custom profile keeps the selected connection priorities. '
          'Use fresh device measurements and avoid assuming a fixed activity workload.',
        );
        break;

      default:
        reasonCodes.add('ACTIVITY_PROFILE_UNRECOGNIZED');
        recommendations.add(
          'Use the balanced strategy until a supported activity profile '
          'is selected.',
        );
    }
  }

  bool _validMeasurement(double? value) =>
      value != null && value.isFinite && value >= 0;
}
