import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class DgInstalledApp {
  const DgInstalledApp({
    required this.package,
    required this.label,
    required this.icon,
  });

  final String package;
  final String label;
  final Uint8List? icon;
}

/// Talks to android/…/DeGlitchDeviceBridge.kt. On other platforms, or when
/// that file has not been added yet, every call reports "not available".
class DgDeviceBridge {
  DgDeviceBridge._();
  static final DgDeviceBridge instance = DgDeviceBridge._();

  static const MethodChannel _channel = MethodChannel('deglitch/device');

  bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<T?> _call<T>(String method, [Object? arguments]) async {
    if (!isAndroid) return null;
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on MissingPluginException {
      debugPrint('DēGlitch device bridge is not registered in MainActivity.');
      return null;
    } on PlatformException catch (error) {
      debugPrint('DēGlitch device bridge "$method" failed: $error');
      return null;
    }
  }

  /// Speech events: ready, partial, final, end and error.
  void listenToVoice(void Function(Map<Object?, Object?> event)? onEvent) {
    if (!isAndroid) return;
    _channel.setMethodCallHandler(
      onEvent == null
          ? null
          : (call) async {
              final event = call.arguments;
              if (call.method == 'voice' && event is Map<Object?, Object?>) {
                onEvent(event);
              }
            },
    );
  }

  /// Null means the Android part is missing.
  Future<bool?> voiceAvailable() => _call<bool>('voiceAvailable');

  Future<bool> microphonePermission() async =>
      await _call<bool>('micPermission') ?? false;

  Future<bool> startVoice(String language, List<String> hints) async =>
      await _call<bool>('voiceStart', {'language': language, 'hints': hints}) ??
      false;

  Future<void> cancelVoice() => _call<bool>('voiceCancel');

  Future<void> speak(String text, String language) =>
      _call<bool>('speak', {'text': text, 'language': language});

  Future<void> stopSpeaking() => _call<bool>('stopSpeaking');

  Future<bool> startBlocking(List<String> excluded) async =>
      await _call<bool>('startBlocking', {'excluded': excluded}) ?? false;

  Future<void> stopBlocking() => _call<bool>('stopBlocking');

  /// Null means the Android part is missing.
  Future<bool?> isBlocking() => _call<bool>('isBlocking');

  Future<bool> openVpnSettings() async =>
      await _call<bool>('openVpnSettings') ?? false;

  Future<bool> openAppSettings() async =>
      await _call<bool>('openAppSettings') ?? false;

  Future<bool> saveTextFile(String name, String text) async =>
      await _call<bool>('saveTextFile', {'name': name, 'text': text}) ?? false;

  Future<Map<String, Object?>?> permissions() async {
    final raw = await _call<Map<Object?, Object?>>('permissions');
    return raw?.map((key, value) => MapEntry('$key', value));
  }

  Future<List<DgInstalledApp>?> installedApps() async {
    final raw = await _call<List<Object?>>('installedApps');
    return raw
        ?.whereType<Map<Object?, Object?>>()
        .map(
          (app) => DgInstalledApp(
            package: '${app['package']}',
            label: '${app['label']}',
            icon: app['icon'] is Uint8List ? app['icon']! as Uint8List : null,
          ),
        )
        .toList();
  }
}
