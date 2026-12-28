import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' as http;

/// Calls a trusted Firebase Admin endpoint that creates a Firebase reset
/// action link and sends it through DēGlitch's branded email template.
/// The endpoint returns the same success response for unknown email addresses.
class DgBrandedEmailService {
  DgBrandedEmailService._();

  static final DgBrandedEmailService instance = DgBrandedEmailService._();

  static const String _region = 'us-central1';
  static const String _endpointOverride = String.fromEnvironment(
    'DEGLITCH_PASSWORD_RESET_URL',
  );
  static const Duration _timeout = Duration(seconds: 18);

  Future<void> requestPasswordReset(String value) async {
    final email = value.trim().toLowerCase();
    if (email.isEmpty) {
      throw const DgBrandedEmailException('Enter your email address.');
    }

    final projectId = Firebase.app().options.projectId;
    if (projectId == null || projectId.isEmpty) {
      throw const DgBrandedEmailException(
        'The Firebase project configuration is unavailable. Please try again.',
      );
    }

    final endpoint = _endpointOverride.trim().isNotEmpty
        ? Uri.parse(_endpointOverride.trim())
        : Uri.https(
            '$_region-$projectId.cloudfunctions.net',
            'requestPasswordReset',
          );

    try {
      final response = await http
          .post(
            endpoint,
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'email': email}),
          )
          .timeout(_timeout);

      if (response.statusCode == 404) {
        throw const DgBrandedEmailException(
          'The branded email endpoint was not found (HTTP 404). '
          'Deploy the requestPasswordReset Cloud Function or verify its URL.',
        );
      }
      if (response.statusCode == 429) {
        throw const DgBrandedEmailException(
          'Too many reset requests were made. Please wait and try again.',
        );
      }
      if (response.statusCode != 200) {
        throw const DgBrandedEmailException(
          'We could not send the reset email right now. Please try again later.',
        );
      }

      final body = jsonDecode(response.body);
      if (body is! Map<String, dynamic> || body['ok'] != true) {
        throw const DgBrandedEmailException(
          'We could not confirm the reset request. Please try again.',
        );
      }
    } on DgBrandedEmailException {
      rethrow;
    } catch (error, stackTrace) {
      // Keep internal details out of the user-facing message.
      // ignore: avoid_print
      print('DēGlitch branded reset-email request failed: $error\n$stackTrace');
      throw const DgBrandedEmailException(
        'We could not send the reset email. Check your connection and try again.',
      );
    }
  }
}

class DgBrandedEmailException implements Exception {
  const DgBrandedEmailException(this.message);
  final String message;

  @override
  String toString() => message;
}
