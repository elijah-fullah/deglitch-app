import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_auth_providers_dart/firebase_auth_providers_dart.dart'
    as desktop_oauth;

import '../config/google_desktop_oauth.dart';

/// Firebase-managed Google and Apple OAuth flows.
///
/// Web Google and Apple use Firebase's popup flow. Android keeps the official
/// Google Sign-In plugin. Windows, macOS and Linux use the system browser with
/// Google's installed-app OAuth flow (loopback + PKCE), then exchange the
/// Google ID token for a Firebase credential.
///
/// Apple remains explicitly gated until its provider configuration is ready.
class AuthProviderService {
  AuthProviderService._();

  /// Apple remains unavailable until Apple Developer enrollment and the
  /// Firebase/Apple Services ID configuration are complete. Enable explicitly
  /// at build time with --dart-define=DEGLITCH_ENABLE_APPLE_SIGN_IN=true.
  static const bool appleSignInEnabled = bool.fromEnvironment(
    'DEGLITCH_ENABLE_APPLE_SIGN_IN',
    defaultValue: false,
  );

  /// Google is enabled on web, Android and supported desktop platforms.
  /// iOS remains disabled as in the current rollout.

  static bool get googleSignInEnabled {
    if (kIsWeb) return true;

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return true;

      case TargetPlatform.windows:
      case TargetPlatform.macOS:
      case TargetPlatform.linux:
        return GoogleDesktopOAuth.isConfigured;

      case TargetPlatform.iOS:
      case TargetPlatform.fuchsia:
        return false;
    }
  }

  /// How long to wait for the user to finish in the browser.
  static const Duration _desktopSignInTimeout = Duration(minutes: 3);

  static final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  static Future<void>? _googleInitialization;

  /// True when Google sign-in continues in the user's own browser, where the
  /// Google accounts that are already signed in can be picked from a list.
  static bool get opensSystemBrowser => _isDesktopNative;

  static bool get _isDesktopNative =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.linux);

  static Future<UserCredential> signInWithGoogle() async {
    if (!googleSignInEnabled) {
      throw FirebaseAuthException(
        code: 'google-sign-in-temporarily-unavailable',
        message:
            'Google sign-in is currently unavailable on this platform. '
            'Use email and password instead.',
      );
    }

    if (kIsWeb) {
      final provider = GoogleAuthProvider()
        ..addScope('email')
        ..setCustomParameters({'prompt': 'select_account'});
      return FirebaseAuth.instance.signInWithPopup(provider);
    }

    if (_isDesktopNative) {
      return _signInWithGoogleDesktop();
    }

    return _signInWithGoogleAndroid();
  }

  static Future<UserCredential> _signInWithGoogleDesktop() async {
    if (!GoogleDesktopOAuth.isConfigured) {
      throw FirebaseAuthException(
        code: 'google-desktop-oauth-not-configured',
        message:
            'Paste the Google Desktop OAuth client into '
            'lib/config/google_desktop_oauth.dart.',
      );
    }

    try {
      final oauthResult = await desktop_oauth
          .authorizeWithOAuthLoopback(
            desktop_oauth.OAuthLoopbackProvider.google(
              clientId: GoogleDesktopOAuth.clientId.trim(),
              clientSecret: GoogleDesktopOAuth.clientSecret.trim(),
              customParameters: const {'prompt': 'select_account'},
            ),
          )
          .timeout(_desktopSignInTimeout);

      final idToken = oauthResult.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw FirebaseAuthException(
          code: 'google-id-token-missing',
          message:
              'Google did not return an ID token. Check the Desktop OAuth '
              'client and Firebase Google provider configuration.',
        );
      }

      final credential = GoogleAuthProvider.credential(
        idToken: idToken,
        accessToken: oauthResult.accessToken,
      );
      return await FirebaseAuth.instance.signInWithCredential(credential);
    } on TimeoutException {
      throw FirebaseAuthException(
        code: 'timeout',
        message: 'Google sign-in was not finished in the browser.',
      );
    } on FirebaseAuthException catch (error) {
      debugPrint('[GOOGLE DESKTOP SIGN-IN] ${error.code}: ${error.message}');
      rethrow;
    } catch (error) {
      debugPrint('[GOOGLE DESKTOP SIGN-IN] Failed: $error');
      throw FirebaseAuthException(
        code: 'google-desktop-sign-in-failed',
        message:
            'Google sign-in could not be completed. Check your connection '
            'and Desktop OAuth client configuration.',
      );
    }
  }

  static Future<UserCredential> _signInWithGoogleAndroid() async {
    final pendingInitialization = _googleInitialization;
    if (pendingInitialization != null) {
      await pendingInitialization;
    } else {
      final initialization = _googleSignIn.initialize();
      _googleInitialization = initialization;
      try {
        await initialization;
      } catch (_) {
        _googleInitialization = null;
        rethrow;
      }
    }

    if (!_googleSignIn.supportsAuthenticate()) {
      throw FirebaseAuthException(
        code: 'operation-not-supported-in-this-environment',
        message: 'Google sign-in is not supported on this platform.',
      );
    }

    try {
      final googleUser = await _googleSignIn.authenticate();
      final googleAuthentication = googleUser.authentication;
      final idToken = googleAuthentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw FirebaseAuthException(
          code: 'google-id-token-missing',
          message:
              'Google did not return an ID token. Check OAuth client setup.',
        );
      }

      final credential = GoogleAuthProvider.credential(idToken: idToken);
      return await FirebaseAuth.instance.signInWithCredential(credential);
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        throw FirebaseAuthException(
          code: 'cancelled-popup-request',
          message: 'Google sign-in was cancelled.',
        );
      }
      throw FirebaseAuthException(
        code: 'google-sign-in-failed',
        message: error.description ?? error.toString(),
      );
    }
  }

  static Future<UserCredential> signInWithApple() {
    if (!appleSignInEnabled) {
      throw FirebaseAuthException(
        code: 'apple-sign-in-not-configured',
        message:
            'Apple Sign-In will be enabled after Apple Developer enrollment '
            'and Firebase configuration are complete.',
      );
    }

    final provider = AppleAuthProvider()
      ..addScope('email')
      ..addScope('name');
    final auth = FirebaseAuth.instance;
    if (kIsWeb) return auth.signInWithPopup(provider);
    return auth.signInWithProvider(provider);
  }
}
