import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_wireguard/flutter_wireguard.dart' as wg;

import '../widgets/dg_privacy_pages.dart';
import 'connection_history_service.dart';
import 'dg_ui_text.dart';
import 'device_bridge.dart';
import 'kill_switch_service.dart';
import 'wireguard_service.dart';

/// Starts the protection features and carries out the Security & Privacy
/// switches. Shared by the user, admin and super screens.
class AppProtectionService {
  AppProtectionService._();
  static final AppProtectionService instance = AppProtectionService._();

  StreamSubscription<wg.TunnelStatus>? _status;

  void start() {
    if (kIsWeb || _status != null) return;
    _status = WireGuardService.instance.statusStream.listen((status) {
      if (status.name != WireGuardService.tunnelName) return;
      KillSwitchService.instance.onTunnelState(
        up: status.state == wg.TunnelState.up,
        changing: WireGuardService.instance.isChangingTunnel,
      );
    }, onError: (Object error) => debugPrint('Kill switch status error: $error'));
  }

  Future<void> stop() async {
    await _status?.cancel();
    _status = null;
  }

  /// Runs after sign-in, for that user only.
  Future<void> onSignedIn() async {
    try {
      final removed = await ConnectionHistoryService.instance.applyRetention();
      if (removed > 0) debugPrint('Removed $removed sessions older than 30 days.');
    } catch (error) {
      debugPrint('History clean-up will run again next time: $error');
    }
  }

  Future<void> onSwitchChanged(
    BuildContext context,
    String label,
    bool value,
  ) async {
    switch (label) {
      case 'Kill switch':
        if (!value) {
          await KillSwitchService.instance.release();
        } else if (context.mounted) {
          await _explainKillSwitch(context);
        }
      case 'Secure DNS preference':
        await _offerReconnect(context);
      case 'History retention preference':
        if (value) await onSignedIn();
    }
  }

  static Future<void> _explainKillSwitch(BuildContext context) async {
    final bridge = DgDeviceBridge.instance;
    final ready = bridge.isAndroid && await bridge.isBlocking() != null;
    if (!context.mounted) return;
    final open = await _ask(
      context,
      title: ready ? 'Kill switch is on' : 'Not available on this device yet',
      message: ready
          ? 'If the VPN drops while DēGlitch is running, your internet is blocked until it reconnects.\n\nFor full protection, also after a restart or if Android closes the app, open Android VPN settings, tap the gear next to DēGlitch, and switch on "Always-on VPN" and "Block connections without VPN".'
          : 'Your choice is saved, but this version of the app can\'t block traffic on this device. Please don\'t rely on the kill switch here.',
      action: ready ? 'Open VPN settings' : null,
    );
    if (open) await bridge.openVpnSettings();
  }

  static Future<void> _offerReconnect(BuildContext context) async {
    if (kIsWeb) return;
    final status = await WireGuardService.instance.getStatus();
    if (status?.state != wg.TunnelState.up || !context.mounted) return;
    final now = await _ask(
      context,
      title: 'Reconnect to apply this change?',
      message:
          'Your current VPN connection still uses the old setting. Reconnecting takes a few seconds.',
      action: 'Reconnect now',
    );
    if (now) await reconnect();
  }

  static Future<void> reconnect() async {
    try {
      await WireGuardService.instance.reconnectWithCurrentSettings();
    } catch (error) {
      debugPrint('Reconnect with new settings failed: $error');
    }
  }

  static Future<bool> _ask(
    BuildContext context, {
    required String title,
    required String message,
    String? action,
  }) async =>
      await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: DgText(title),
          content: DgText(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: DgText(action == null ? 'OK' : 'Later'),
            ),
            if (action != null)
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: DgText(action),
              ),
          ],
        ),
      ) ??
      false;

  void openPage(BuildContext context, String title) {
    final page = switch (title) {
      'App permissions' => const DgAppPermissionsPage(),
      'Privacy details' => const DgPrivacyDetailsPage(),
      'Export my data' => const DgExportDataPage(),
      'Split Tunneling' => const DgSplitTunnelPage(),
      _ => null,
    };
    if (page == null) return;
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }
}
