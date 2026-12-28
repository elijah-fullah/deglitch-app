import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'security_privacy_settings_service.dart';

/// Applies Secure DNS and Split Tunneling to a profile just before it starts.
/// The stored profile is never changed.
class TunnelOptionsService {
  TunnelOptionsService._();
  static final TunnelOptionsService instance = TunnelOptionsService._();

  /// Cloudflare's malware-blocking resolvers, reached through the tunnel.
  static const List<String> secureDnsServers = <String>[
    '1.1.1.2',
    '1.0.0.2',
    '2606:4700:4700::1112',
    '2606:4700:4700::1002',
  ];

  static final RegExp _package = RegExp(r'^[A-Za-z]\w*(\.\w+)+$');

  String get _splitKey =>
      'deglitch_split_tunnel_${FirebaseAuth.instance.currentUser?.uid ?? 'signed_out'}';

  bool get supportsSplitTunneling =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<List<String>> excludedApps() async {
    if (!supportsSplitTunneling) return const <String>[];
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_splitKey) ?? const <String>[])
        .where(_package.hasMatch)
        .toList();
  }

  Future<void> saveExcludedApps(Iterable<String> packages) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _splitKey,
      packages.where(_package.hasMatch).toSet().toList()..sort(),
    );
  }

  Future<String> prepare(String config) async {
    var secureDns = true;
    var excluded = const <String>[];
    try {
      final settings = await SecurityPrivacySettingsService.instance
          .loadLocal();
      secureDns = settings.secureDnsPreference;
      excluded = await excludedApps();
    } catch (error) {
      debugPrint('Tunnel options could not be read; using defaults: $error');
    }
    return apply(config, secureDns: secureDns, excludedApps: excluded);
  }

  /// Edits only the [Interface] section.
  static String apply(
    String config, {
    required bool secureDns,
    required List<String> excludedApps,
  }) {
    final output = <String>[];
    var inInterface = false;
    for (final line in config.replaceAll('\r\n', '\n').split('\n')) {
      final trimmed = line.trim().toLowerCase();
      if (trimmed.startsWith('[')) inInterface = trimmed == '[interface]';
      if (inInterface) {
        final key = trimmed.split('=').first.trim();
        if (secureDns && key == 'dns') continue;
        if (key == 'excludedapplications' || key == 'includedapplications') {
          continue;
        }
      }
      output.add(line);
      if (trimmed == '[interface]') {
        if (secureDns) output.add('DNS = ${secureDnsServers.join(', ')}');
        if (excludedApps.isNotEmpty) {
          output.add('ExcludedApplications = ${excludedApps.join(', ')}');
        }
      }
    }
    return output.join('\n');
  }
}
