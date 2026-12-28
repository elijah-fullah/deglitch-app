import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'ai_endpoint_config_service.dart';

/// Registers this app installation with the authenticated DēGlitch API.
/// Firebase Admin credentials stay on the server; the app only sends its FCM
/// token together with its own short-lived Firebase ID token.
class PushNotificationException implements Exception {
  const PushNotificationException(this.message);
  final String message;

  @override
  String toString() => message;
}

class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  bool _started = false;
  String? _currentFcmToken;
  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;

  Future<void> start() async {
    // Browser push requires a separately configured Firebase web VAPID key
    // and messaging service worker. Never run the native registration flow.
    if (kIsWeb || _started) return;
    _started = true;

    try {
      // iOS can present remote notifications while the app is foregrounded.
      // Android's notification payload is displayed by FCM in background;
      // while foregrounded, the Firestore inbox updates in real time.
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await _messaging.setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );
      }

      _authSubscription = _auth.authStateChanges().listen((user) {
        if (user != null) {
          unawaited(
            _registerIfAlreadyAuthorized().catchError((Object error) {
              debugPrint('FCM authorization refresh is unavailable: $error');
            }),
          );
        }
      });

      _tokenSubscription = _messaging.onTokenRefresh.listen((token) async {
        _currentFcmToken = token;
        try {
          final settings = await _messaging.getNotificationSettings();
          final authorized =
              settings.authorizationStatus == AuthorizationStatus.authorized ||
              settings.authorizationStatus == AuthorizationStatus.provisional;
          if (authorized && _auth.currentUser != null) {
            await _registerTokenWithApi(token);
          }
        } catch (error) {
          debugPrint('FCM token refresh could not be registered: $error');
        }
      });

      _foregroundSubscription = FirebaseMessaging.onMessage.listen((message) {
        // The Firestore-backed inbox updates immediately while the app is open.
        // Background/terminated notifications are shown by the Android/iOS
        // FCM SDK; iOS foreground presentation is enabled above.
        debugPrint(
          'DēGlitch push received in foreground: ${message.messageId ?? 'no-id'}',
        );
      });

      await _registerIfAlreadyAuthorized();
    } catch (error) {
      // Push is optional and must never block app startup or VPN access.
      debugPrint('Push notification initialization unavailable: $error');
    }
  }

  /// Explicitly request permission when the user taps Enable notifications.
  Future<bool> registerCurrentInstallation({
    bool requestPermission = true,
  }) async {
    if (kIsWeb) {
      throw const PushNotificationException(
        'Browser push notifications are not configured for this DēGlitch web build. The web inbox remains available; device push is supported by the native app.',
      );
    }
    final user = _auth.currentUser;
    if (user == null) {
      throw const PushNotificationException(
        'Sign in to DēGlitch before enabling push notifications.',
      );
    }

    try {
      var settings = await _messaging.getNotificationSettings();
      if (settings.authorizationStatus == AuthorizationStatus.notDetermined &&
          requestPermission) {
        settings = await _messaging.requestPermission(
          alert: true,
          badge: true,
          sound: true,
          provisional: false,
        );
      }

      final authorized =
          settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
      if (!authorized) {
        if (settings.authorizationStatus == AuthorizationStatus.denied) {
          throw const PushNotificationException(
            'Notification permission is denied for DēGlitch. Enable notifications in Android Settings → Apps → DēGlitch → Notifications, then try again.',
          );
        }
        throw const PushNotificationException(
          'Notification permission was not granted. Allow notifications when Android asks.',
        );
      }

      final token = await _messaging.getToken();
      if (token == null || token.isEmpty) {
        throw const PushNotificationException(
          'Firebase Messaging did not return an FCM token. Check Google Play services, Firebase Android configuration, and the device internet connection.',
        );
      }

      _currentFcmToken = token;
      await _registerTokenWithApi(token);
      return true;
    } on PushNotificationException {
      rethrow;
    } on SocketException {
      throw const PushNotificationException(
        'The DēGlitch API server could not be reached. Check the configured API URL and server availability.',
      );
    } on HandshakeException {
      throw const PushNotificationException(
        'A secure TLS connection to the DēGlitch API could not be established.',
      );
    } catch (error) {
      debugPrint('FCM registration failed: $error');
      throw PushNotificationException(
        'Firebase push setup failed: ${_safeError(error)}',
      );
    }
  }

  String _safeError(Object error) {
    final text = error.toString();
    // Never include an FCM registration token or Firebase ID token in UI text.
    if (text.length > 240) return text.substring(0, 240);
    return text;
  }

  Future<void> _registerIfAlreadyAuthorized() async {
    final settings = await _messaging.getNotificationSettings();
    final authorized =
        settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
    if (authorized) {
      await registerCurrentInstallation(requestPermission: false);
    }
  }

  Future<void> _registerTokenWithApi(String token) => _post(
    '/v1/notifications/register-device',
    {'token': token, 'platform': defaultTargetPlatform.name},
  );

  /// Call before FirebaseAuth.signOut() so this installation is unbound from
  /// the previous account. A failed network request never prevents sign-out.
  Future<void> unregisterCurrentInstallation() async {
    if (kIsWeb || _auth.currentUser == null) return;
    try {
      final token = _currentFcmToken ?? await _messaging.getToken();
      if (token == null || token.isEmpty) return;
      await _post('/v1/notifications/unregister-device', {'token': token});
    } catch (error) {
      debugPrint('Push token could not be removed before sign-out: $error');
    } finally {
      _currentFcmToken = null;
    }
  }

  Future<void> _post(String path, Map<String, dynamic> body) async {
    final user = _auth.currentUser;
    if (user == null)
      throw StateError('Sign in to register push notifications.');
    final idToken = await user.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      throw StateError('A Firebase ID token could not be obtained.');
    }

    final baseUri = await AiEndpointConfigService().loadForecastApiBaseUri();
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final request = await client.postUrl(baseUri.resolve(path));
      request.headers
        ..set(HttpHeaders.acceptHeader, 'application/json')
        ..set(HttpHeaders.contentTypeHeader, 'application/json; charset=utf-8')
        ..set(HttpHeaders.authorizationHeader, 'Bearer $idToken');
      request.add(utf8.encode(jsonEncode(body)));
      final response = await request.close().timeout(
        const Duration(seconds: 20),
      );
      final responseBody = await utf8.decoder
          .bind(response)
          .join()
          .timeout(const Duration(seconds: 20));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        var detail = 'Push registration failed (HTTP ${response.statusCode}).';
        try {
          final decoded = jsonDecode(responseBody);
          if (decoded is Map<String, dynamic> && decoded['detail'] is String) {
            detail = decoded['detail'] as String;
          }
        } catch (_) {
          // Keep the concise HTTP status message for non-JSON responses.
        }
        if (response.statusCode == 404 && detail == 'Not Found') {
          throw const PushNotificationException(
            'The notification API is not deployed on the configured server yet (HTTP 404: /v1/notifications/register-device). Deploy the DēGlitch notification API and restart the API service.',
          );
        }
        if (response.statusCode == 401) {
          throw const PushNotificationException(
            'The API rejected your Firebase sign-in token. Sign out and sign in again.',
          );
        }
        if (response.statusCode == 503) {
          throw PushNotificationException(
            'The API cannot access Firebase Admin credentials or FCM: $detail',
          );
        }
        throw PushNotificationException('Push registration failed: $detail');
      }
    } on PushNotificationException {
      rethrow;
    } on SocketException {
      throw const PushNotificationException(
        'The DēGlitch notification service cannot be reached. Check the API server and configured URL.',
      );
    } on HandshakeException {
      throw const PushNotificationException(
        'A secure connection to the notification service could not be established.',
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<void> dispose() async {
    await _authSubscription?.cancel();
    await _tokenSubscription?.cancel();
    await _foregroundSubscription?.cancel();
    _authSubscription = null;
    _tokenSubscription = null;
    _foregroundSubscription = null;
    _started = false;
  }
}
