import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' as http;

class SignupEmailAvailabilityException implements Exception {
  const SignupEmailAvailabilityException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Performs a pre-OTP email availability check against the trusted Firebase
/// Admin backend. This must fail closed: if the backend is unavailable, no SMS
/// is sent and the user is asked to retry.
class SignupEmailAvailabilityService {
  SignupEmailAvailabilityService._();
  static final SignupEmailAvailabilityService instance =
      SignupEmailAvailabilityService._();

  static const String _region = 'us-central1';
  // Set this to the exact URL printed by `firebase deploy` if Gen 2 uses a
  // run.app URL or the default cloudfunctions.net endpoint is disabled.
  static const String _endpointOverride = String.fromEnvironment(
    'DEGLITCH_SIGNUP_EMAIL_CHECK_URL',
  );
  static const Duration _timeout = Duration(seconds: 12);

  Future<bool> isEmailAvailable(String value) async {
    final email = value.trim().toLowerCase();
    if (email.isEmpty) {
      throw const SignupEmailAvailabilityException(
        'Enter your email address before continuing.',
      );
    }

    final projectId = Firebase.app().options.projectId;
    if (projectId == null || projectId.isEmpty) {
      throw const SignupEmailAvailabilityException(
        'The Firebase project configuration is unavailable. Please try again.',
      );
    }

    final endpoint = _endpointOverride.trim().isNotEmpty
        ? Uri.parse(_endpointOverride.trim())
        : Uri.https(
            '$_region-$projectId.cloudfunctions.net',
            'checkSignupEmail',
          );

    try {
      final response = await http
          .post(
            endpoint,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email}),
          )
          .timeout(_timeout);

      if (response.statusCode == 429) {
        throw const SignupEmailAvailabilityException(
          'Too many sign-up checks were made. Please wait a little and try again.',
        );
      }

      if (response.statusCode == 404) {
        throw const SignupEmailAvailabilityException(
          'The sign-up verification endpoint was not found (HTTP 404). '
          'Deploy the checkSignupEmail Cloud Function or verify its URL. '
          'No SMS was sent.',
        );
      }

      if (response.statusCode != 200) {
        throw SignupEmailAvailabilityException(
          'We could not check this email right now (HTTP ${response.statusCode}). '
          'No SMS was sent. Please try again.',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> || decoded['available'] is! bool) {
        throw const SignupEmailAvailabilityException(
          'The email availability service returned an invalid response. Please try again.',
        );
      }

      return decoded['available'] as bool;
    } on SignupEmailAvailabilityException {
      rethrow;
    } catch (error, stackTrace) {
      // Keep diagnostics in the device log, but do not expose backend details
      // or internal identifiers in the user-facing message.
      // ignore: avoid_print
      print('Signup email availability request failed: $error\n$stackTrace');
      throw const SignupEmailAvailabilityException(
        'We could not verify whether this email is available. '
        'Check your connection and try again. No SMS was sent.',
      );
    }
  }
}
