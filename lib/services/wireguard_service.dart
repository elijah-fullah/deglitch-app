import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_wireguard/flutter_wireguard.dart' as wg;
import 'package:flutter_wireguard/flutter_wireguard.dart' show DeGlitchNativeAutoConnect;

// This project uses lib/model/ (singular), matching the imports in the
// supplied Home and Servers screens.
import '../model/de_glitch_server.dart';
import 'connection_history_service.dart';
import 'kill_switch_service.dart';
import 'more_preferences_service.dart';
import 'tunnel_options_service.dart';

/// Loads one server's own WireGuard profile.
///
/// Each catalogue entry has an independent .conf file and private key. A
/// connection to one profile never loads or depends on another profile.
abstract class WireGuardProfileProvider {
  Future<String> loadProfile(DeGlitchServer server);
}

/// Private-development-build provider for the locally held test profiles.
///
/// The .conf files contain private keys. Never ship these shared credentials
/// in a public release. Production should use an authenticated per-install
/// provisioning provider instead.
class BundledDevelopmentProfileProvider implements WireGuardProfileProvider {
  const BundledDevelopmentProfileProvider();

  @override
  Future<String> loadProfile(DeGlitchServer server) async {
    if (kReleaseMode) {
      throw StateError(
        'Bundled test credentials are disabled in release builds. '
        'Configure per-install VPN provisioning before public distribution.',
      );
    }

    try {
      return (await rootBundle.loadString(server.assetConfigPath)).trim();
    } on FlutterError {
      throw StateError(
        'The ${server.name} profile is missing: ${server.assetConfigPath}. '
        'Add this profile file to the Flutter assets and rebuild the app.',
      );
    }
  }
}

/// Multi-profile WireGuard service for DēGlitch.
///
/// IMPORTANT: initialize() restores selection metadata only. It deliberately
/// does not preload all six .conf files. connectToServer() loads and validates
/// ONLY the requested profile. A missing reference/other profile therefore
/// cannot prevent any of the remaining profiles from connecting.
///
/// The native plugin uses one Android VPN service name ('deglitch'), so only
/// one full-tunnel profile can be active on this device at a time. Switching
/// profiles stops that tunnel and starts it with the selected profile's own
/// configuration. The profiles do not depend on one another.
class WireGuardService {
  WireGuardService({
    FlutterSecureStorage? storage,
    WireGuardProfileProvider? profileProvider,
  }) : _storage = storage ?? const FlutterSecureStorage(),
       _profileProvider =
           profileProvider ?? const BundledDevelopmentProfileProvider();

  static final WireGuardService instance = WireGuardService();

  static const String tunnelName = 'deglitch';
  static const String _selectedServerKey = 'deglitch.wireguard.selected.v3';
  static const String _activeServerKey = 'deglitch.wireguard.active.v3';
  static const String _defaultMovedKey = 'deglitch.wireguard.default_moved.v1';
  static const String _recentServersKey = 'deglitch.wireguard.recent.v1';
  static const String _profileKeyPrefix = 'deglitch.wireguard.profile.v3.';
  static const int _maxConfigBytes = 100 * 1024;

  final FlutterSecureStorage _storage;
  final WireGuardProfileProvider _profileProvider;

  final ValueNotifier<String> selectedServerIdNotifier = ValueNotifier<String>(
    DeGlitchServerCatalogue.defaultServerId,
  );
  final ValueNotifier<String?> activeServerIdNotifier = ValueNotifier<String?>(
    null,
  );
  final ValueNotifier<List<String>> recentlyUsedServerIdsNotifier =
      ValueNotifier<List<String>>(<String>[]);

  Stream<wg.TunnelStatus> get statusStream => wg.statusStream();

  Future<void>? _initializationFuture;
  Future<void> _historyWriteQueue = Future<void>.value();

  String _profileStorageKey(String serverId) =>
      '$_profileKeyPrefix${DeGlitchServerCatalogue.canonicalId(serverId)}';

  /// Restores only the selected and active profile IDs.
  ///
  /// It does NOT load any profile asset. Profile loading is lazy and isolated
  /// to the exact server passed to connectToServer().
  Future<void> initialize() async {
    final pending = _initializationFuture;
    if (pending != null) {
      await pending;
      return;
    }

    final future = _restoreSelectionMetadata();
    _initializationFuture = future;
    try {
      await future;
    } catch (_) {
      _initializationFuture = null;
      rethrow;
    }
  }

  Future<void> _restoreSelectionMetadata() async {
    final storedSelection = await _storage.read(key: _selectedServerKey);
    final selectedId =
        storedSelection != null &&
            DeGlitchServerCatalogue.containsId(storedSelection)
        ? DeGlitchServerCatalogue.canonicalId(storedSelection)
        : DeGlitchServerCatalogue.defaultServerId;

    final storedActive = await _storage.read(key: _activeServerKey);
    final activeId =
        storedActive != null && DeGlitchServerCatalogue.containsId(storedActive)
        ? DeGlitchServerCatalogue.canonicalId(storedActive)
        : null;

    selectedServerIdNotifier.value = await _moveOffOldDefault(selectedId);
    activeServerIdNotifier.value = activeId;
    final recentRaw = await _storage.read(key: _recentServersKey);
    if (recentRaw != null) {
      try {
        final decoded = jsonDecode(recentRaw);
        if (decoded is List) {
          recentlyUsedServerIdsNotifier.value = decoded
              .whereType<String>()
              .where(DeGlitchServerCatalogue.containsId)
              .map(DeGlitchServerCatalogue.canonicalId)
              .toSet()
              .toList();
        }
      } catch (_) {
        recentlyUsedServerIdsNotifier.value = <String>[];
      }
    }
  }

  /// Singapore used to be the automatic default. Installations that still
  /// have it saved move to the current default once; a later choice is kept.
  Future<String> _moveOffOldDefault(String selectedId) async {
    if (await _storage.read(key: _defaultMovedKey) != null) return selectedId;
    await _storage.write(key: _defaultMovedKey, value: 'true');
    if (selectedId != DeGlitchServerCatalogue.singaporeServerId) {
      return selectedId;
    }
    const next = DeGlitchServerCatalogue.defaultServerId;
    await _storage.write(key: _selectedServerKey, value: next);
    return next;
  }

  /// Load/validate/cache ONLY this server's profile.
  Future<String> _loadProfileFor(DeGlitchServer server) async {
    final storageKey = _profileStorageKey(server.id);
    final cached = await _storage.read(key: storageKey);

    if (cached != null && cached.trim().isNotEmpty) {
      final config = cached.trim();
      try {
        _validateConfig(config, expectedServer: server);
        return config;
      } on FormatException {
        // A profile may have been cached by an earlier development build.
        // Discard only this server's invalid cache, then reload this server's
        // own bundled/provisioned profile. Never fall back to another server.
        await _storage.delete(key: storageKey);
      }
    }

    final config = (await _profileProvider.loadProfile(server)).trim();
    _validateConfig(config, expectedServer: server);
    await _storage.write(key: storageKey, value: config);
    return config;
  }

  /// Returns the local gateway profiles needed by a native OS VPN supervisor.
  /// Profiles are loaded through the same validated secure provider as a
  /// normal connection. Callers must pass them directly to a native secure
  /// store (Apple Packet Tunnel Keychain) and must never log or cloud-sync them.
  Future<List<Map<String, String>>> loadAutoConnectProfiles() async {
    await initialize();
    final profiles = <Map<String, String>>[];
    for (final server in DeGlitchServerCatalogue.servers) {
      final config = await _loadProfileFor(server);
      profiles.add({
        'id': server.id,
        'name': server.name,
        'endpointId': server.endpointId,
        'probeHost': server.qualityProbeHost,
        'probePort': '51821',
        'config': await TunnelOptionsService.instance.prepare(config),
      });
    }
    return profiles;
  }

  Future<bool> hasProfile(String serverId) async {
    if (!DeGlitchServerCatalogue.containsId(serverId)) return false;
    final canonicalId = DeGlitchServerCatalogue.canonicalId(serverId);
    final cached = await _storage.read(key: _profileStorageKey(canonicalId));
    return cached != null && cached.trim().isNotEmpty;
  }

  /// Loads and validates a known recovery profile before a potentially
  /// disruptive switch. This does not start or stop the active tunnel.
  Future<void> prepareProfile(String serverId) async {
    if (!DeGlitchServerCatalogue.containsId(serverId)) {
      throw ArgumentError.value(serverId, 'serverId', 'Unknown DēGlitch server location.');
    }
    await initialize();
    await _loadProfileFor(DeGlitchServerCatalogue.byId(serverId));
  }

  Future<String> getSelectedServerId() async {
    await initialize();
    return selectedServerIdNotifier.value;
  }

  Future<String?> getActiveServerId() async {
    await initialize();
    // Apple Packet Tunnel can change gateways from inside its native extension
    // while Flutter is suspended. Prefer that native active profile whenever
    // the Darwin extension provides it, then reconcile local diagnostics state.
    try {
      final capabilities = await DeGlitchNativeAutoConnect.instance.capabilities();
      if (capabilities['platform'] == 'darwin' &&
          capabilities['nativeBackgroundSupervisor'] == true) {
        final nativeId = await DeGlitchNativeAutoConnect.instance.activeGatewayId();
        if (nativeId != null && DeGlitchServerCatalogue.containsId(nativeId)) {
          final canonical = DeGlitchServerCatalogue.canonicalId(nativeId);
          activeServerIdNotifier.value = canonical;
          await _persistActiveProfile(canonical);
          return canonical;
        }
      }
    } catch (_) {
      // Fall back to app-persisted ID if the native channel is not ready.
    }
    return activeServerIdNotifier.value;
  }

  Future<void> selectServer(String serverId) async {
    if (!DeGlitchServerCatalogue.containsId(serverId)) {
      throw ArgumentError.value(
        serverId,
        'serverId',
        'Unknown DēGlitch server location.',
      );
    }

    final canonicalId = DeGlitchServerCatalogue.canonicalId(serverId);
    await initialize();
    await _storage.write(key: _selectedServerKey, value: canonicalId);
    selectedServerIdNotifier.value = canonicalId;
  }

  int _tunnelChanges = 0;

  /// True while a tunnel is being started or replaced, so Auto-connect does
  /// not mistake the short gap for a lost connection.
  bool get isChangingTunnel => _tunnelChanges > 0;

  /// Connects using the requested server's own profile file.
  ///
  /// No other profile asset is read or required by this operation.
  Future<void> connectToServer(
    String serverId, {
    bool strictStatus = false,
  }) async {
    _tunnelChanges++;
    try {
      await _connectToServer(serverId, strictStatus: strictStatus);
    } finally {
      _tunnelChanges--;
    }
  }

  /// Stops a tunnel that no longer works so another server can be tried.
  /// Unlike [disconnect], this keeps Auto-connect switched on.
  Future<void> stopForSwitch() async {
    _tunnelChanges++;
    try {
      final status = await getStatus();
      if (status?.state == wg.TunnelState.up) {
        await KillSwitchService.instance.beforeSwitch();
        await wg.stop(tunnelName);
      }
      activeServerIdNotifier.value = null;
      unawaited(_persistClearedActiveProfile());
      unawaited(_queueHistoryWrite(() => _finishHistory(successful: false, status: status)));
    } finally {
      _tunnelChanges--;
    }
  }

  Future<void> _connectToServer(
    String serverId, {
    required bool strictStatus,
  }) async {
    if (!DeGlitchServerCatalogue.containsId(serverId)) {
      throw ArgumentError.value(
        serverId,
        'serverId',
        'Unknown DēGlitch server location.',
      );
    }

    serverId = DeGlitchServerCatalogue.canonicalId(serverId);
    await initialize();
    final server = DeGlitchServerCatalogue.byId(serverId);
    final config = await _loadProfileFor(server);

    final currentStatus = strictStatus
        ? await getStatusStrict()
        : await getStatus();
    final currentActiveId = activeServerIdNotifier.value;

    if (currentStatus?.state == wg.TunnelState.up &&
        currentActiveId == serverId) {
      await selectServer(serverId);
      await _persistActiveProfile(serverId);
      await _recordRecentServer(serverId);
      return;
    }

    // The platform exposes one active VPN service for this app. Stop the
    // current DēGlitch tunnel before starting the selected profile.
    if (currentStatus?.state == wg.TunnelState.up) {
      // With the kill switch on, nothing may leave the phone in the short gap
      // between the two tunnels.
      await KillSwitchService.instance.beforeSwitch();
      // Stop the native tunnel first. Connection-history persistence must not
      // delay the user's profile switch or the visible connection state.
      await wg.stop(tunnelName);
      activeServerIdNotifier.value = null;
      unawaited(_persistClearedActiveProfile());
      unawaited(_queueHistoryWrite(() => _finishHistory(successful: true, status: currentStatus)));
      await Future<void>.delayed(const Duration(milliseconds: 150));
    }

    await selectServer(serverId);
    activeServerIdNotifier.value = null;
    await _storage.delete(key: _activeServerKey);

    try {
      // Set the Darwin app-group marker before starting/restarting the Packet
      // Tunnel. The extension reads it synchronously in startTunnel(); writing
      // it only after wg.start() could expose a stale previous profile id.
      try {
        await DeGlitchNativeAutoConnect.instance.setActiveGatewayId(server.id);
      } catch (_) {
        // Non-Darwin native bridges do not implement the App Group marker.
      }
      await wg.start(
        tunnelName,
        await TunnelOptionsService.instance.prepare(config),
      );
      await KillSwitchService.instance.tunnelStarted();
      // Reconcile the Apple Packet Tunnel extension's app-group active profile
      // so a later native best-server switch remains visible to diagnostics.
      try {
        await DeGlitchNativeAutoConnect.instance.setActiveGatewayId(server.id);
      } on MissingPluginException {
        // Only Apple platforms implement this marker.
      } catch (error) {
        debugPrint('Native active gateway marker update deferred: $error');
      }
      // Publish the confirmed native start immediately. Secure-storage and
      // Firestore bookkeeping continue in the background.
      activeServerIdNotifier.value = serverId;
      // Persist the active profile before the caller can navigate to
      // Diagnostics or the app can be backgrounded. This prevents a stale
      // previously selected gateway from being attributed to the live tunnel.
      await _persistActiveProfile(serverId);
      unawaited(_recordRecentServerSafely(serverId));
      unawaited(_queueHistoryWrite(() => _startHistorySession(server)));
    } catch (_) {
      activeServerIdNotifier.value = null;
      unawaited(_persistClearedActiveProfile());
      rethrow;
    }
  }

  /// Connects the currently selected profile.
  Future<void> connect() async {
    final serverId = await getSelectedServerId();
    await connectToServer(serverId);
  }

  Future<void> disconnect({bool strictStatus = false}) async {
    _tunnelChanges++;
    try {
      await _disconnect(strictStatus: strictStatus);
    } finally {
      _tunnelChanges--;
      await KillSwitchService.instance.userDisconnected();
    }
  }

  /// Restarts the current tunnel so changed DNS, split tunneling or profile
  /// settings take effect. Returns false when nothing was connected.
  Future<bool> reconnectWithCurrentSettings() async {
    final status = await getStatus();
    final serverId = await getActiveServerId();
    if (status?.state != wg.TunnelState.up || serverId == null) return false;
    await stopForSwitch();
    await connectToServer(serverId);
    return true;
  }

  Future<void> _disconnect({required bool strictStatus}) async {
    // A deliberate user disconnect is an explicit opt-out from persistent
    // reconnect. This central guard covers Home, Servers and desktop controls.
    await _pauseAutoConnectForManualDisconnect();
    final status = strictStatus
        ? await getStatusStrict()
        : await getStatus();
    if (status?.state == wg.TunnelState.up) {
      // Complete the native stop before performing non-critical history I/O.
      await wg.stop(tunnelName);
      activeServerIdNotifier.value = null;
      unawaited(_persistClearedActiveProfile());
      unawaited(_queueHistoryWrite(() => _finishHistory(successful: true, status: status)));
      return;
    }
    activeServerIdNotifier.value = null;
    unawaited(_persistClearedActiveProfile());
  }


  Future<void> _pauseAutoConnectForManualDisconnect() async {
    try {
      final current = await MorePreferencesService.instance.load();
      if (!current.autoConnect) return;
      final paused = MorePreferences(
        autoConnect: false,
        liteMode: current.liteMode,
        dataSaver: current.dataSaver,
      );
      await MorePreferencesService.instance.saveLocalOnly(paused);
      unawaited(
        MorePreferencesService.instance.syncToAccount(paused).catchError((Object error) {
          debugPrint('Auto-connect pause account sync deferred: $error');
        }),
      );
    } catch (error) {
      // save() writes the device-local value before cloud sync may fail.
      debugPrint('Manual disconnect could not sync auto-connect pause: $error');
    }
  }

  /// Call when native status reports that the tunnel went down unexpectedly.
  Future<void> markDisconnected() async {
    final status = await getStatus();
    if (status?.state == wg.TunnelState.up) return;

    await _finishHistory(successful: false, status: status);
    activeServerIdNotifier.value = null;
    await _storage.delete(key: _activeServerKey);
  }

  Future<void> _queueHistoryWrite(Future<void> Function() write) {
    final next = _historyWriteQueue.then((_) => write());
    _historyWriteQueue = next.catchError((Object error) {
      debugPrint('Queued connection-history update failed: $error');
    });
    return next;
  }

  Future<void> _persistActiveProfile(String serverId) async {
    try {
      await _storage.write(key: _activeServerKey, value: serverId);
    } catch (error) {
      debugPrint('Active VPN profile could not be persisted: $error');
    }
  }

  Future<void> _persistClearedActiveProfile() async {
    try {
      await _storage.delete(key: _activeServerKey);
    } catch (error) {
      debugPrint('Cleared VPN profile marker could not be persisted: $error');
    }
  }

  Future<void> _recordRecentServerSafely(String serverId) async {
    try {
      await _recordRecentServer(serverId);
    } catch (error) {
      debugPrint('Recent VPN profile could not be saved: $error');
    }
  }

  Future<void> _startHistorySession(DeGlitchServer server) async {
    try {
      await ConnectionHistoryService.instance.startSession(server);
    } catch (error) {
      debugPrint('Connection history could not be started: $error');
    }
  }

  Future<void> _recordRecentServer(String serverId) async {
    final canonicalId = DeGlitchServerCatalogue.canonicalId(serverId);
    final recent = <String>[
      canonicalId,
      ...recentlyUsedServerIdsNotifier.value
          .map(DeGlitchServerCatalogue.canonicalId)
          .where((id) => id != canonicalId),
    ].take(10).toList();
    recentlyUsedServerIdsNotifier.value = recent;
    await _storage.write(key: _recentServersKey, value: jsonEncode(recent));
  }

  Future<void> _finishHistory({
    required bool successful,
    required wg.TunnelStatus? status,
  }) async {
    try {
      await ConnectionHistoryService.instance.finishActiveSession(
        successful: successful,
        bytesReceived: status?.rx,
        bytesSent: status?.tx,
      );
    } catch (error) {
      debugPrint('Connection history could not be updated: $error');
    }
  }

  Future<List<String>> getRecentlyUsedServerIds() async {
    await initialize();
    return List<String>.unmodifiable(recentlyUsedServerIdsNotifier.value);
  }

  Future<wg.TunnelStatus?> getStatus() async {
    try {
      return await wg.status(tunnelName);
    } catch (_) {
      return null;
    }
  }

  /// Reads native tunnel status without swallowing permission or driver errors.
  ///
  /// `flutter_wireguard` reports `unknown tunnel '<name>'` when `status()` is
  /// called before a tunnel has ever been created. That is a normal
  /// disconnected/first-connect state, not a connection failure. Enumerate
  /// tunnels first and query status only when this tunnel is registered. Any
  /// failure to enumerate (for example, a denied Windows UAC prompt or a
  /// broken native broker) is deliberately allowed to propagate to the UI.
  Future<wg.TunnelStatus?> getStatusStrict() async {
    final names = await wg.tunnelNames();
    if (!names.contains(tunnelName)) {
      // Clear a stale app-side active marker if Windows no longer has the
      // corresponding native tunnel registered. Keep the selected profile.
      activeServerIdNotifier.value = null;
      await _storage.delete(key: _activeServerKey);
      return null;
    }

    return await wg.status(tunnelName);
  }

  /// Backward-compatible check for the currently selected cached profile.
  Future<bool> hasConfig() async {
    final serverId = await getSelectedServerId();
    return hasProfile(serverId);
  }

  Future<String?> getServerLabel() async {
    final serverId = await getSelectedServerId();
    return DeGlitchServerCatalogue.byId(serverId).name;
  }

  /// Removes only the selected profile from secure storage.
  Future<void> removeConfig() async {
    final serverId = await getSelectedServerId();
    await _storage.delete(key: _profileStorageKey(serverId));
  }

  void _validateConfig(
    String config, {
    required DeGlitchServer expectedServer,
  }) {
    if (config.isEmpty || utf8.encode(config).length > _maxConfigBytes) {
      throw const FormatException(
        'The DēGlitch connection profile is empty or too large.',
      );
    }

    bool has(RegExp pattern) => pattern.hasMatch(config);
    final valid =
        has(RegExp(r'^\s*\[Interface\]\s*$', multiLine: true)) &&
        has(RegExp(r'^\s*\[Peer\]\s*$', multiLine: true)) &&
        has(RegExp(r'^\s*PrivateKey\s*=\s*\S+', multiLine: true)) &&
        has(RegExp(r'^\s*Address\s*=\s*\S+', multiLine: true)) &&
        has(RegExp(r'^\s*PublicKey\s*=\s*\S+', multiLine: true)) &&
        has(RegExp(r'^\s*Endpoint\s*=\s*\S+', multiLine: true)) &&
        has(RegExp(r'^\s*AllowedIPs\s*=\s*\S+', multiLine: true));

    if (!valid) {
      throw const FormatException(
        'A profile must contain valid Interface and Peer sections.',
      );
    }

    final addressLine =
        RegExp(
          r'^\s*Address\s*=\s*(.+)$',
          multiLine: true,
        ).firstMatch(config)?.group(1) ??
        '';

    // WireGuard clients commonly write multiple addresses as a comma-separated
    // list, but some exporters/formatters may separate them with whitespace.
    // Extract CIDRs instead of relying on one delimiter.
    final addresses =
        RegExp(r'(?:\b(?:\d{1,3}\.){3}\d{1,3}|[0-9a-fA-F:]+)/\d{1,3}')
            .allMatches(addressLine)
            .map((match) => match.group(0)!.toLowerCase())
            .toSet();

    final expectedIpv4 = expectedServer.ipv4Cidr.toLowerCase();
    final expectedIpv6 = expectedServer.ipv6Cidr.toLowerCase();
    if (!addresses.contains(expectedIpv4) ||
        !addresses.contains(expectedIpv6)) {
      throw FormatException(
        'The ${expectedServer.name} profile address mismatch. '
        'Expected $expectedIpv4 and $expectedIpv6; found ${addresses.join(', ')}.',
      );
    }

    final peerSections = config.split(
      RegExp(r'^\s*\[Peer\]\s*$', multiLine: true),
    );
    if (peerSections.length < 2) {
      throw const FormatException('The secure connection peer section is missing.');
    }

    final serverKey = RegExp(
      r'^\s*PublicKey\s*=\s*(\S+)\s*$',
      multiLine: true,
    ).firstMatch(peerSections[1])?.group(1);

    if (serverKey != expectedServer.serverPublicKey) {
      throw FormatException(
        'The ${expectedServer.name} profile has an unexpected gateway public key.',
      );
    }

    final endpoint = RegExp(
      r'^\s*Endpoint\s*=\s*(\S+)\s*$',
      multiLine: true,
    ).firstMatch(config)?.group(1);

    if (endpoint != expectedServer.wireGuardEndpoint) {
      throw FormatException(
        'The ${expectedServer.name} profile does not use its registered IPv6 gateway endpoint.',
      );
    }

    final allowedIpsLine = RegExp(
      r'^\s*AllowedIPs\s*=\s*(.+)$',
      multiLine: true,
    ).firstMatch(config)?.group(1) ?? '';
    final allowedIps = allowedIpsLine
        .split(',')
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toSet();
    if (!allowedIps.contains('0.0.0.0/0') || !allowedIps.contains('::/0')) {
      throw FormatException(
        'The ${expectedServer.name} profile must route both IPv4 and IPv6 traffic through the VPN.',
      );
    }
  }
}
