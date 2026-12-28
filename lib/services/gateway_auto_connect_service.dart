import 'package:flutter/foundation.dart';
import 'package:flutter_wireguard/flutter_wireguard.dart' as wg;

import '../model/de_glitch_server.dart';
import 'connection_intent_service.dart';
import 'gateway_connection_gate.dart';
import 'gateway_quality_probe_service.dart';
import 'gateway_server_selection_service.dart';
import 'server_recommendation_service.dart';
import 'more_preferences_service.dart';
import 'wireguard_service.dart';

/// Result of enabling persistent DēGlitch auto-connect.
///
/// When a tunnel is already active, enabling this preference keeps the tunnel
/// unless fresh independent underlay measurements justify a best-server switch.
/// If its gateway identity is missing, a known recovery profile is prepared
/// before switching; the selected card is never claimed to be the active server.
class GatewayAutoConnectOutcome {
  const GatewayAutoConnectOutcome({
    required this.server,
    required this.wasAlreadyConnected,
    required this.selectedByMeasuredRanking,
    required this.tunnelUp,
    required this.postConnectProbeVerified,
    required this.preferenceSyncedToAccount,
    this.detail,
  });

  /// Null means a native tunnel is up but its gateway identity is not known.
  /// The UI must not guess from the highlighted/selected server card.
  final DeGlitchServer? server;
  final bool wasAlreadyConnected;
  final bool selectedByMeasuredRanking;
  final bool tunnelUp;
  final bool postConnectProbeVerified;
  final bool preferenceSyncedToAccount;
  final String? detail;
}

/// Enables the persistent "Best available server" policy on all supported
/// native platforms. When a tunnel is already active, it immediately measures
/// candidates using native underlay probes and may switch only after the
/// selection service verifies the replacement and can restore the prior tunnel
/// on failure. If independent measurements are unavailable, it keeps the
/// current verified tunnel and leaves the preference enabled for retry.
class GatewayAutoConnectService {
  GatewayAutoConnectService({
    WireGuardService? wireGuard,
    GatewayServerSelectionService? selection,
    GatewayQualityProbeService? probes,
    MorePreferencesService? morePreferences,
  }) : _wireGuard = wireGuard ?? WireGuardService.instance,
       _selection = selection ?? GatewayServerSelectionService(),
       _probes = probes ?? GatewayQualityProbeService(),
       _morePreferences = morePreferences ?? MorePreferencesService.instance;

  final WireGuardService _wireGuard;
  final GatewayServerSelectionService _selection;
  final GatewayQualityProbeService _probes;
  final MorePreferencesService _morePreferences;

  /// Turns Auto-connect on and connects to the best server for the saved
  /// activity preferences and network profile.
  Future<GatewayAutoConnectOutcome> enable({bool strictStatus = true}) =>
      GatewayConnectionGate.run(() => _enable(strictStatus: strictStatus));

  Future<GatewayAutoConnectOutcome> _enable({
    required bool strictStatus,
  }) async {
    if (kIsWeb || !const {
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.windows,
      TargetPlatform.macOS,
      TargetPlatform.linux,
    }.contains(defaultTargetPlatform)) {
      throw UnsupportedError('DēGlitch auto-connect requires a supported native app.');
    }

    await _wireGuard.initialize();
    final savedPreferences = await _morePreferences.load();
    final intent = await ConnectionIntentService.instance.load();
    final useStrictStatus =
        strictStatus && defaultTargetPlatform == TargetPlatform.windows;
    final currentStatus = await _readCurrentStatus(
      strictStatus: useStrictStatus,
    );

    if (currentStatus?.state == wg.TunnelState.up) {
      final activeId = await _wireGuard.getActiveServerId();

      // An unknown active ID is not a reason to reject the user's opt-in.
      // Persist Auto-connect first, then attempt an underlay-only ranking. If
      // no safe candidate exists, leave the existing tunnel running and retry
      // during later supervisor assessments.
      final preferenceSynced = await _persistEnabled(savedPreferences);
      final activeIdKnown = activeId != null &&
          DeGlitchServerCatalogue.containsId(activeId);
      final recoveryId = activeIdKnown
          ? activeId
          : await _wireGuard.getSelectedServerId();

      try {
        final ranking = await _selection.connectRecommended(
          activity: intent.activity,
          preferLowLatency: intent.preferLowLatency,
          preferStability: intent.preferStability,
          strictStatus: useStrictStatus,
          allowActiveTunnelSwitch: true,
          onAssessed: ServerRecommendationService.instance.offer,
          recoveryServerId: activeIdKnown ? null : recoveryId,
        );
        final connected = await _waitForTunnelUp(strictStatus: useStrictStatus);
        if (connected?.state != wg.TunnelState.up) {
          throw StateError('The best available gateway did not reach native VPN UP state.');
        }
        return GatewayAutoConnectOutcome(
          server: ranking.server,
          wasAlreadyConnected: true,
          selectedByMeasuredRanking: true,
          tunnelUp: true,
          postConnectProbeVerified: ranking.postConnectVerification?.hasEnoughSamples == true,
          preferenceSyncedToAccount: preferenceSynced,
          detail: !activeIdKnown
              ? 'Auto-connect is enabled. The previously unidentified active tunnel was replaced with ${ranking.server.name}, selected from fresh independent underlay measurements.'
              : 'Auto-connect is enabled for the best currently measured gateway. DēGlitch will continue reassessing candidates while the native app or platform supervisor is active.',
        );
      } catch (error) {
        // A failed switch is rolled back by the selection service. With an
        // unknown starting identity, the prevalidated selected profile is the
        // recovery target; it is never described as the original server.
        final after = await _readCurrentStatus(strictStatus: useStrictStatus);
        final resultingId = after?.state == wg.TunnelState.up
            ? await _wireGuard.getActiveServerId()
            : null;
        if (resultingId != null && DeGlitchServerCatalogue.containsId(resultingId)) {
          await _wireGuard.selectServer(resultingId);
          return GatewayAutoConnectOutcome(
            server: DeGlitchServerCatalogue.byId(resultingId),
            wasAlreadyConnected: true,
            selectedByMeasuredRanking: false,
            tunnelUp: true,
            postConnectProbeVerified: false,
            preferenceSyncedToAccount: preferenceSynced,
            detail: !activeIdKnown
                ? 'Auto-connect is enabled. A best-server switch could not be verified, so the known recovery profile ${DeGlitchServerCatalogue.byId(resultingId).name} is connected. $error'
                : 'Auto-connect is enabled, but a fresh independent comparison was not sufficient. The verified ${DeGlitchServerCatalogue.byId(resultingId).name} tunnel was kept. DēGlitch will retry when new underlay measurements are available. $error',
          );
        }
        if (after?.state == wg.TunnelState.up && !activeIdKnown) {
          return GatewayAutoConnectOutcome(
            server: null,
            wasAlreadyConnected: true,
            selectedByMeasuredRanking: false,
            tunnelUp: true,
            postConnectProbeVerified: false,
            preferenceSyncedToAccount: preferenceSynced,
            detail: 'Auto-connect is enabled. Your existing DēGlitch tunnel was left running because no fresh, independent gateway ranking was available. DēGlitch will retry its best-server assessment automatically. The active gateway identity is still unverified. $error',
          );
        }
        rethrow;
      }
    }
    // Persist the user's one-time opt-in before any connection attempt so a
    // transient startup/network failure can be retried by the app supervisor.
    final preferenceSynced = await _persistEnabled(savedPreferences);

    GatewayServerRanking? ranking;
    Object? rankingFailure;
    try {
      ranking = await _selection.connectRecommended(
        activity: intent.activity,
        preferLowLatency: intent.preferLowLatency,
        preferStability: intent.preferStability,
        strictStatus: useStrictStatus,
        allowActiveTunnelSwitch: true,
          onAssessed: ServerRecommendationService.instance.offer,
      );
    } catch (error) {
      rankingFailure = error;
    }

    if (ranking != null) {
      final status = await _waitForTunnelUp(strictStatus: useStrictStatus);
      if (status?.state != wg.TunnelState.up) {
        throw StateError(
          'The selected gateway ${ranking.server.name} did not reach native VPN UP state.',
        );
      }
      return GatewayAutoConnectOutcome(
        server: ranking.server,
        wasAlreadyConnected: false,
        selectedByMeasuredRanking: true,
        tunnelUp: true,
        postConnectProbeVerified:
            ranking.postConnectVerification?.hasEnoughSamples == true,
        preferenceSyncedToAccount: preferenceSynced,
        detail: rankingFailure?.toString(),
      );
    }

    // If a ranked connection started but its final verification raised an
    // error, retain the verified native tunnel instead of switching it twice.
    final statusAfterRanking = await _readCurrentStatus(
      strictStatus: useStrictStatus,
    );
    final activeAfterRanking = statusAfterRanking?.state == wg.TunnelState.up
        ? await _wireGuard.getActiveServerId()
        : null;
    if (activeAfterRanking != null &&
        DeGlitchServerCatalogue.containsId(activeAfterRanking)) {
      final server = DeGlitchServerCatalogue.byId(activeAfterRanking);
      await _wireGuard.selectServer(server.id);
      return GatewayAutoConnectOutcome(
        server: server,
        wasAlreadyConnected: false,
        selectedByMeasuredRanking: false,
        tunnelUp: true,
        postConnectProbeVerified: false,
        preferenceSyncedToAccount: preferenceSynced,
        detail:
            'The tunnel is up, but the quality comparison could not be verified. The active ${server.name} tunnel was kept. $rankingFailure',
      );
    }

    // A restricted network may require DēGlitch before external quality probes
    // work. In that case preserve the user's last explicitly selected profile;
    // never label it as the best-performing gateway.
    final preferredId = await _selection.fallbackServerId();
    await _wireGuard.connectToServer(
      preferredId,
      strictStatus: useStrictStatus,
    );
    final connectedStatus = await _waitForTunnelUp(
      strictStatus: useStrictStatus,
    );
    if (connectedStatus?.state != wg.TunnelState.up) {
      throw StateError(
        'Auto-connect could not establish the saved ${DeGlitchServerCatalogue.byId(preferredId).name} profile. The preference remains enabled for the next retry. ${rankingFailure ?? ''}',
      );
    }

    final server = DeGlitchServerCatalogue.byId(preferredId);
    var probeVerified = false;
    String? probeNote;
    try {
      final verification = await _probes.probeServer(
        server,
        measuredWhileDglitchTunnelActive: true,
        activeDglitchServerId: server.id,
      );
      await _probes.recordMeasurement(verification);
      probeVerified = verification.hasEnoughSamples;
      if (!probeVerified) {
        probeNote =
            'The tunnel is up, but its post-connect quality probe returned ${verification.responses}/${verification.attempts} samples.';
      }
    } catch (error) {
      probeNote =
          'The tunnel is up; its post-connect quality probe was unavailable: $error';
    }

    return GatewayAutoConnectOutcome(
      server: server,
      wasAlreadyConnected: false,
      selectedByMeasuredRanking: false,
      tunnelUp: true,
      postConnectProbeVerified: probeVerified,
      preferenceSyncedToAccount: preferenceSynced,
      detail: probeNote ??
          'No fresh comparable candidate measurements were available, so the previously selected gateway was used instead of claiming a best-server ranking. $rankingFailure',
    );
  }

  Future<bool> _persistEnabled(MorePreferences current) async {
    final enabled = MorePreferences(
      autoConnect: true,
      liteMode: current.liteMode,
      dataSaver: current.dataSaver,
    );
    // Saved on the device first. The account copy may be slow or unreachable
    // before the VPN is up, so it must not hold the connection back.
    await _morePreferences.saveLocalOnly(enabled);
    try {
      await _morePreferences
          .syncToAccount(enabled)
          .timeout(const Duration(seconds: 3));
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<wg.TunnelStatus?> _readCurrentStatus({
    required bool strictStatus,
  }) async {
    if (!strictStatus) return _wireGuard.getStatus();

    try {
      final strict = await _wireGuard.getStatusStrict();
      if (strict != null) return strict;
      // Some native plugin versions can enumerate the shared tunnel
      // differently from status(). Cross-check before assuming it is down.
      return await _wireGuard.getStatus();
    } catch (error) {
      final fallback = await _wireGuard.getStatus();
      if (fallback != null) return fallback;
      rethrow;
    }
  }

  Future<wg.TunnelStatus?> _waitForTunnelUp({required bool strictStatus}) async {
    wg.TunnelStatus? latest;
    for (var attempt = 0; attempt < 20; attempt++) {
      latest = await _readCurrentStatus(strictStatus: strictStatus);
      if (latest?.state == wg.TunnelState.up) return latest;
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    return latest;
  }
}
