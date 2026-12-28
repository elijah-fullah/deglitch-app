import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_wireguard/flutter_wireguard.dart' as wg;

// This project uses lib/model/ (singular), matching the imports in the
// supplied Home and Servers screens.
import '../model/de_glitch_server.dart';
import 'connection_history_service.dart';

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

  Future<bool> hasProfile(String serverId) async {
    if (!DeGlitchServerCatalogue.containsId(serverId)) return false;
    final canonicalId = DeGlitchServerCatalogue.canonicalId(serverId);
    final cached = await _storage.read(key: _profileStorageKey(canonicalId));
    return cached != null && cached.trim().isNotEmpty;
  }

  Future<String> getSelectedServerId() async {
    await initialize();
    return selectedServerIdNotifier.value;
  }

  Future<String?> getActiveServerId() async {
    await initialize();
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

  /// Connects using the requested server's own profile file.
  ///
  /// No other profile asset is read or required by this operation.
  Future<void> connectToServer(
    String serverId, {
    bool strictStatus = false,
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
      await _recordRecentServer(serverId);
      return;
    }

    // The platform exposes one active VPN service for this app. Stop the
    // current DēGlitch tunnel before starting the selected profile.
    if (currentStatus?.state == wg.TunnelState.up) {
      await _finishHistory(successful: true, status: currentStatus);
      await wg.stop(tunnelName);
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }

    await selectServer(serverId);
    activeServerIdNotifier.value = null;
    await _storage.delete(key: _activeServerKey);

    try {
      await wg.start(tunnelName, config);
      await _storage.write(key: _activeServerKey, value: serverId);
      activeServerIdNotifier.value = serverId;
      await _recordRecentServer(serverId);
      try {
        await ConnectionHistoryService.instance.startSession(server);
      } catch (error) {
        debugPrint('Connection history could not be started: $error');
      }
    } catch (_) {
      activeServerIdNotifier.value = null;
      await _storage.delete(key: _activeServerKey);
      rethrow;
    }
  }

  /// Connects the currently selected profile.
  Future<void> connect() async {
    final serverId = await getSelectedServerId();
    await connectToServer(serverId);
  }

  Future<void> disconnect({bool strictStatus = false}) async {
    final status = strictStatus
        ? await getStatusStrict()
        : await getStatus();
    if (status?.state == wg.TunnelState.up) {
      await _finishHistory(successful: true, status: status);
      await wg.stop(tunnelName);
    }
    activeServerIdNotifier.value = null;
    await _storage.delete(key: _activeServerKey);
  }

  /// Call when native status reports that the tunnel went down unexpectedly.
  Future<void> markDisconnected() async {
    final status = await getStatus();
    if (status?.state == wg.TunnelState.up) return;

    await _finishHistory(successful: false, status: status);
    activeServerIdNotifier.value = null;
    await _storage.delete(key: _activeServerKey);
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
