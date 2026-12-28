import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class EmailSignupOtpException implements Exception {
  const EmailSignupOtpException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Calls the trusted DēGlitch Functions endpoints for numeric email OTP signup.
class EmailSignupOtpService {
  EmailSignupOtpService._();
  static final EmailSignupOtpService instance = EmailSignupOtpService._();

  static const String _region = 'us-central1';
  static const Duration _sendTimeout = Duration(seconds: 50);
  static const Duration _verifyTimeout = Duration(seconds: 30);

  Uri _endpoint(String functionName) {
    final projectId = Firebase.app().options.projectId;
    if (projectId == null || projectId.isEmpty) {
      throw const EmailSignupOtpException(
        'The Firebase project configuration is unavailable. Please try again.',
      );
    }
    return Uri.https(
      '$_region-$projectId.cloudfunctions.net',
      functionName,
    );
  }

  Map<String, dynamic> _decode(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {
      // A non-JSON response is converted into a safe user-facing message below.
    }
    return const <String, dynamic>{};
  }

  void _logResponse(
    String endpoint,
    http.Response response,
    Map<String, dynamic> body,
  ) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    // Log only the endpoint, HTTP status and server error key. Never log the
    // user's email address, OTP, Firebase token, or SMTP credentials.
    debugPrint(
      '[EMAIL OTP] $endpoint returned HTTP ${response.statusCode}; '
      'error=${body['error'] ?? 'unrecognized-response'}',
    );
  }

  Never _throwFor(http.Response response, Map<String, dynamic> body) {
    final error = body['error']?.toString() ?? '';
    if (response.statusCode == 404 || response.statusCode == 405) {
      throw const EmailSignupOtpException(
        'The DēGlitch email verification service is not available. '
        'Please try again later.',
      );
    }
    if (response.statusCode == 409 || error == 'email-in-use') {
      throw const EmailSignupOtpException(
        'An account with this email already exists. Please sign in instead.',
      );
    }
    if (response.statusCode == 429 || error.contains('rate-limited')) {
      final retry = body['retryAfterSeconds'];
      final seconds = retry is num ? retry.toInt() : 60;
      throw EmailSignupOtpException(
        'Too many verification requests. Please wait about $seconds seconds and try again.',
      );
    }
    if (response.statusCode == 410 || error.contains('expired')) {
      throw const EmailSignupOtpException(
        'That verification code has expired. Request a new one.',
      );
    }
    if (error == 'invalid-code' || error == 'invalid-or-expired-code') {
      throw const EmailSignupOtpException(
        'That code is incorrect. Check the six digits and try again.',
      );
    }
    if (response.statusCode == 503 || error.contains('delivery-unavailable')) {
      throw const EmailSignupOtpException(
        'DēGlitch could not send the verification email. Please try again later.',
      );
    }
    if (response.statusCode >= 500) {
      throw const EmailSignupOtpException(
        'The DēGlitch email verification service encountered an error. '
        'Please try again later.',
      );
    }
    throw EmailSignupOtpException(
      response.statusCode == 401 || response.statusCode == 403
          ? 'Your verification session could not be confirmed. Please request a new code.'
          : 'The email verification request was rejected. Please check the details and try again.',
    );
  }

  Future<void> sendSignupCode({
    required String email,
    required String displayName,
  }) async {
    final uri = _endpoint('sendSignupEmailOtp');
    try {
      final response = await http
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': email.trim().toLowerCase(),
              'displayName': displayName.trim(),
            }),
          )
          .timeout(_sendTimeout);
      final body = _decode(response);
      _logResponse('sendSignupEmailOtp', response, body);
      if (response.statusCode != 200 || body['ok'] != true) {
        _throwFor(response, body);
      }
    } on EmailSignupOtpException {
      rethrow;
    } on http.ClientException {
      throw const EmailSignupOtpException(
        'DēGlitch could not reach the email verification service. Check your connection and try again.',
      );
    } on FormatException {
      throw const EmailSignupOtpException(
        'The email verification service returned an unexpected response.',
      );
    } catch (error) {
      if (error.toString().contains('TimeoutException')) {
        throw const EmailSignupOtpException(
          'The email service is taking too long to respond. Please try again.',
        );
      }
      rethrow;
    }
  }

  Future<String> verifySignupCode({
    required String email,
    required String code,
  }) async {
    try {
      final response = await http
          .post(
            _endpoint('verifySignupEmailOtp'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': email.trim().toLowerCase(),
              'code': code.trim(),
            }),
          )
          .timeout(_verifyTimeout);
      final body = _decode(response);
      _logResponse('verifySignupEmailOtp', response, body);
      final token = body['customToken'];
      if (response.statusCode != 200 || token is! String || token.isEmpty) {
        _throwFor(response, body);
      }
      return token;
    } on EmailSignupOtpException {
      rethrow;
    } on http.ClientException {
      throw const EmailSignupOtpException(
        'DēGlitch could not reach the verification service. Check your connection and try again.',
      );
    } catch (error) {
      if (error.toString().contains('TimeoutException')) {
        throw const EmailSignupOtpException(
          'Code verification is taking too long. Please try again.',
        );
      }
      rethrow;
    }
  }

  /// Marks the currently authenticated, OTP-approved email account as verified.
  Future<void> completeSignupVerification() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw const EmailSignupOtpException(
        'Your verification session has expired. Please start again.',
      );
    }
    final token = await user.getIdToken(true);
    if (token == null || token.isEmpty) {
      throw const EmailSignupOtpException(
        'We could not confirm your Firebase session. Please sign in again.',
      );
    }

    try {
      final response = await http
          .post(
            _endpoint('completeSignupEmailOtp'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(const <String, dynamic>{}),
          )
          .timeout(_verifyTimeout);
      final body = _decode(response);
      _logResponse('completeSignupEmailOtp', response, body);
      if (response.statusCode != 200 || body['emailVerified'] != true) {
        _throwFor(response, body);
      }
    } on EmailSignupOtpException {
      rethrow;
    } on http.ClientException {
      throw const EmailSignupOtpException(
        'DēGlitch could not finish account verification. Check your connection and try again.',
      );
    } catch (error) {
      if (error.toString().contains('TimeoutException')) {
        throw const EmailSignupOtpException(
          'Account verification is taking too long. Please try again.',
        );
      }
      rethrow;
    }
  }
}
