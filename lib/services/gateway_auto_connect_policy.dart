/// Decides when Auto-connect may move a working connection to another server.
///
/// Every switch interrupts the network for a moment, so a better server must
/// be clearly better, several times in a row, and only after a waiting time.
/// This class deliberately has no I/O.
class GatewayAutoConnectPolicy {
  const GatewayAutoConnectPolicy({
    this.minimumImprovementRatio = 0.25,
    this.minimumImprovementPoints = 5,
    this.requiredConsecutiveAssessments = 3,
    this.minimumDwell = const Duration(minutes: 30),
  }) : assert(minimumImprovementRatio > 0 && minimumImprovementRatio < 1),
       assert(requiredConsecutiveAssessments >= 1);

  /// The new server must score at least this much better (lower).
  final double minimumImprovementRatio;
  final double minimumImprovementPoints;

  /// Checks run three minutes apart.
  final int requiredConsecutiveAssessments;

  /// Shortest time to stay on a server before an automatic change.
  final Duration minimumDwell;

  GatewaySwitchDecision evaluate({
    required String? activeGatewayId,
    required String candidateGatewayId,
    required double? activeScore,
    required double? candidateScore,
    required int consecutiveBetterAssessments,
    required DateTime nowUtc,
    DateTime? connectedSinceUtc,
    required bool activeGatewayHealthy,
    bool userChangedSettings = false,
  }) {
    if (activeGatewayId == candidateGatewayId) {
      return const GatewaySwitchDecision(
        false,
        'The active gateway is already best.',
      );
    }
    if (candidateScore == null ||
        !candidateScore.isFinite ||
        candidateScore < 0) {
      return const GatewaySwitchDecision(
        false,
        'Candidate score is unavailable.',
      );
    }

    // A server that is known to be down is left at the second check in a row.
    if (!activeGatewayHealthy) {
      return consecutiveBetterAssessments >= 2
          ? const GatewaySwitchDecision(
              true,
              'Active gateway is unhealthy; fail over.',
            )
          : const GatewaySwitchDecision(
              false,
              'Active gateway looks unhealthy; confirming before switching.',
            );
    }

    final hasActiveScore =
        activeScore != null && activeScore.isFinite && activeScore > 0;
    if (!hasActiveScore && activeGatewayId != null) {
      return const GatewaySwitchDecision(
        false,
        'Active gateway has no comparable fresh score.',
      );
    }
    if (hasActiveScore) {
      final points = activeScore - candidateScore;
      if (points < minimumImprovementPoints ||
          points / activeScore < minimumImprovementRatio) {
        return const GatewaySwitchDecision(
          false,
          'The improvement is too small to interrupt the connection.',
        );
      }
    }

    // The user just asked for something different, so act on it now.
    if (userChangedSettings) {
      return const GatewaySwitchDecision(
        true,
        'Better server for the new settings.',
      );
    }

    if (connectedSinceUtc != null) {
      final dwell = nowUtc.toUtc().difference(connectedSinceUtc.toUtc());
      if (!dwell.isNegative && dwell < minimumDwell) {
        return const GatewaySwitchDecision(
          false,
          'Waiting: connected to this server too recently.',
        );
      }
    }
    if (consecutiveBetterAssessments < requiredConsecutiveAssessments) {
      return const GatewaySwitchDecision(
        false,
        'Waiting: the better server must win several checks in a row.',
      );
    }
    return const GatewaySwitchDecision(
      true,
      'Candidate is consistently and clearly better.',
    );
  }
}

class GatewaySwitchDecision {
  const GatewaySwitchDecision(this.shouldSwitch, this.reason);

  final bool shouldSwitch;
  final String reason;
}
