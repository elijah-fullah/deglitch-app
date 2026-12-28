import 'package:de_glitch/services/wireguard_service.dart';
import 'package:flutter_wireguard/flutter_wireguard.dart' as wg;
import '../model/de_glitch_server.dart';

/// Provides read-only, live connection information to DēGlitch Assistant.
///
/// This service does not connect, disconnect, or switch VPN profiles.
class ConnectionTelemetryService {
  ConnectionTelemetryService._();

  static final ConnectionTelemetryService instance =
      ConnectionTelemetryService._();

  final WireGuardService _wireGuard = WireGuardService.instance;

  /// Reads the current DēGlitch secure-connection status and produces an
  /// explanation using only information actually reported by the device.
  Future<String> getCurrentConnectionSummary() async {
    try {
      await _wireGuard.initialize();

      final status = await _wireGuard.getStatus();

      final selectedId = _wireGuard.selectedServerIdNotifier.value;

      final activeId = _wireGuard.activeServerIdNotifier.value;

      final selectedProfile = _getProfileName(selectedId);

      if (status == null) {
        return '''
I could not retrieve the current DēGlitch connection status.

Selected DēGlitch profile: $selectedProfile

The native connection status is currently unavailable, so I cannot
confirm whether the VPN is connected or report its current traffic.
Please refresh the connection status and try again.
''';
      }

      final tunnelUp = status.state == wg.TunnelState.up;

      final activeProfile = tunnelUp
          ? (activeId != null
                ? _getProfileName(activeId)
                : 'Not recorded by the profile manager')
          : 'None — tunnel is not active';

      final tunnelLabel = switch (status.state) {
        wg.TunnelState.up => 'CONNECTED',
        wg.TunnelState.down => 'DISCONNECTED',
        _ => status.state.name.toUpperCase(),
      };

      final received = _formatBytes(status.rx);
      final sent = _formatBytes(status.tx);
      final handshake = _formatHandshake(status.handshake);

      return '''
Here is the current connection information reported by your device.

CONNECTION STATUS
Tunnel: $tunnelLabel
Active DēGlitch client profile: $activeProfile
Selected client profile: $selectedProfile

DĒGLITCH CONNECTION TRAFFIC
Received: $received
Sent: $sent
Last handshake: $handshake

TELEMETRY AVAILABILITY

The following measurements are not yet available from the current
connection telemetry integration:

• Gateway round-trip time (RTT)
• Gateway packet loss
• Network jitter
• DNS response time
• TCP connection measurements
• HTTPS response measurements
• Packet-count deltas

These figures have not been estimated or invented.

I can currently verify the native connection state, profile information,
traffic counters and handshake timestamp. A complete connection
quality assessment will require additional measurements.
''';
    } catch (error) {
      return 'I could not retrieve your current connection information. '
          'Please refresh the connection status and try again.';
    }
  }

  String _getProfileName(String? profileId) {
    if (profileId == null || profileId.isEmpty) {
      return 'Not available';
    }

    try {
      return '${DeGlitchServerCatalogue.byId(profileId).name} '
          '($profileId)';
    } catch (_) {
      return profileId;
    }
  }

  String _formatBytes(int bytes) {
    if (bytes < 0) return 'Unavailable';

    if (bytes < 1024) {
      return '$bytes B';
    }

    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KiB';
    }

    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MiB';
    }

    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GiB';
  }

  String _formatHandshake(int timestamp) {
    if (timestamp <= 0) {
      return 'No handshake reported';
    }

    final milliseconds = timestamp < 100000000000
        ? timestamp * 1000
        : timestamp;

    final date = DateTime.fromMillisecondsSinceEpoch(milliseconds);
    final age = DateTime.now().difference(date);

    if (age.isNegative) return 'Recent';
    if (age.inSeconds < 60) return '${age.inSeconds} seconds ago';
    if (age.inMinutes < 60) return '${age.inMinutes} minutes ago';
    if (age.inHours < 24) return '${age.inHours} hours ago';

    return '${age.inDays} days ago';
  }
}
