import 'package:flutter/foundation.dart';

/// Selects the wide-screen application experience independently of the
/// underlying authentication/network implementation.
///
/// Browser, Windows, Linux and macOS use the web-style UI and web route tree.
/// Android and iOS use the mobile UI and mobile route tree.
bool get usesDesktopExperience {
  if (kIsWeb) return true;

  return defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.linux ||
      defaultTargetPlatform == TargetPlatform.macOS;
}

/// Firebase Messaging is currently enabled only on the two mobile platforms
/// whose native registration and push-token lifecycle are configured.
bool get supportsNativePushNotifications {
  if (kIsWeb) return false;

  return defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;
}
