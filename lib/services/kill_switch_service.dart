import 'dart:async';

import 'package:flutter/foundation.dart';

import 'device_bridge.dart';
import 'security_privacy_settings_service.dart';
import 'tunnel_options_service.dart';

/// Blocks internet traffic while the VPN is down unexpectedly.
///
/// Works while DēGlitch is running (Android). For protection after a restart
/// or when Android closes the app, the user must also switch on Always-on VPN
/// and "Block connections without VPN" in Android settings; an app is not
/// allowed to switch those on itself.
class KillSwitchService {
  KillSwitchService._();
  static final KillSwitchService instance = KillSwitchService._();

  final DgDeviceBridge _bridge = DgDeviceBridge.instance;

  /// True while traffic is blocked. The app shows a banner for this.
  final ValueNotifier<bool> blocking = ValueNotifier<bool>(false);

  DateTime? _expectedStop;
  bool _tunnelWasUp = false;

  Future<bool> isEnabled() async {
    if (!_bridge.isAndroid) return false;
    try {
      return (await SecurityPrivacySettingsService.instance.loadLocal())
          .killSwitchPreference;
    } catch (_) {
      return false;
    }
  }

  /// Call before the app replaces one tunnel with another.
  Future<void> beforeSwitch() async {
    if (await isEnabled()) await _block();
  }

  /// Call when the real tunnel is running again.
  Future<void> tunnelStarted() async {
    _tunnelWasUp = true;
    await release();
  }

  /// Call when the user disconnects on purpose.
  Future<void> userDisconnected() async {
    _expectedStop = DateTime.now();
    _tunnelWasUp = false;
    await release();
  }

  void onTunnelState({required bool up, required bool changing}) {
    if (up) {
      _tunnelWasUp = true;
      if (!changing && blocking.value) unawaited(release());
      return;
    }
    if (changing || !_tunnelWasUp) return;
    _tunnelWasUp = false;
    final expected = _expectedStop;
    if (expected != null &&
        DateTime.now().difference(expected) < const Duration(seconds: 3)) {
      return;
    }
    unawaited(_blockIfEnabled());
  }

  Future<void> _blockIfEnabled() async {
    if (await isEnabled()) await _block();
  }

  Future<void> _block() async {
    final started = await _bridge.startBlocking(
      await TunnelOptionsService.instance.excludedApps(),
    );
    blocking.value = started;
    if (!started) debugPrint('Kill switch could not block traffic.');
  }

  Future<void> release() async {
    if (_bridge.isAndroid) await _bridge.stopBlocking();
    blocking.value = false;
  }
}
