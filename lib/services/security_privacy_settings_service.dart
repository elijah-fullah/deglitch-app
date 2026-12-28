import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'user_scoped_firestore.dart';

class DgSecurityPrivacySettings {
  const DgSecurityPrivacySettings({
    this.killSwitchPreference = false,
    this.secureDnsPreference = true,
    this.minimizeDiagnostics = true,
    this.clearHistoryAfterThirtyDays = false,
    this.shareClientQualityTelemetry = false,
  });

  final bool killSwitchPreference;
  final bool secureDnsPreference;
  final bool minimizeDiagnostics;
  final bool clearHistoryAfterThirtyDays;
  final bool shareClientQualityTelemetry;

  factory DgSecurityPrivacySettings.fromMap(
    Map<String, dynamic>? data,
  ) => DgSecurityPrivacySettings(
    killSwitchPreference: data?['killSwitchPreference'] == true,
    secureDnsPreference: data?['secureDnsPreference'] != false,
    minimizeDiagnostics: data?['minimizeDiagnostics'] != false,
    clearHistoryAfterThirtyDays: data?['clearHistoryAfterThirtyDays'] == true,
    shareClientQualityTelemetry: data?['shareClientQualityTelemetry'] == true,
  );

  factory DgSecurityPrivacySettings.fromJson(String? raw) {
    if (raw == null || raw.isEmpty) return const DgSecurityPrivacySettings();
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic>
          ? DgSecurityPrivacySettings.fromMap(decoded)
          : const DgSecurityPrivacySettings();
    } catch (_) {
      return const DgSecurityPrivacySettings();
    }
  }

  Map<String, dynamic> toMap() => {
    'killSwitchPreference': killSwitchPreference,
    'secureDnsPreference': secureDnsPreference,
    'minimizeDiagnostics': minimizeDiagnostics,
    'clearHistoryAfterThirtyDays': clearHistoryAfterThirtyDays,
    'shareClientQualityTelemetry': shareClientQualityTelemetry,
    'updatedAt': FieldValue.serverTimestamp(),
    'schemaVersion': 1,
  };

  Map<String, dynamic> toLocalMap() => {
    'killSwitchPreference': killSwitchPreference,
    'secureDnsPreference': secureDnsPreference,
    'minimizeDiagnostics': minimizeDiagnostics,
    'clearHistoryAfterThirtyDays': clearHistoryAfterThirtyDays,
    'shareClientQualityTelemetry': shareClientQualityTelemetry,
  };
}

class SecurityPrivacySyncException implements Exception {
  const SecurityPrivacySyncException(this.message);
  final String message;
  @override
  String toString() => message;
}

class SecurityPrivacySettingsService {
  SecurityPrivacySettingsService._();
  static final instance = SecurityPrivacySettingsService._();

  String get _localKey =>
      'deglitch_security_privacy_${FirebaseAuth.instance.currentUser?.uid ?? 'signed_out'}';

  Future<DocumentReference<Map<String, dynamic>>> _ref() async =>
      (await UserScopedFirestore.instance.currentProfileRef())
          .collection('preferences')
          .doc('security_privacy');

  Future<DgSecurityPrivacySettings> _loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    return DgSecurityPrivacySettings.fromJson(prefs.getString(_localKey));
  }

  Future<void> _saveLocal(DgSecurityPrivacySettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localKey, jsonEncode(settings.toLocalMap()));
  }

  /// Reads device-local consent/settings without starting a cloud stream.
  Future<DgSecurityPrivacySettings> loadLocal() => _loadLocal();

  Stream<DgSecurityPrivacySettings> watch() async* {
    yield await _loadLocal();
    try {
      final ref = await _ref();
      await for (final snapshot in ref.snapshots()) {
        final value = snapshot.exists
            ? DgSecurityPrivacySettings.fromMap(snapshot.data())
            : await _loadLocal();
        await _saveLocal(value);
        yield value;
      }
    } catch (error) {
      debugPrint(
        'Security & Privacy sync unavailable; using local cache: $error',
      );
      yield await _loadLocal();
    }
  }

  Future<void> save(DgSecurityPrivacySettings settings) async {
    await _saveLocal(settings);
    try {
      await (await _ref()).set(settings.toMap(), SetOptions(merge: true));
    } catch (error) {
      final code = error is FirebaseException
          ? error.code
          : error.runtimeType.toString();
      throw SecurityPrivacySyncException(
        'Saved on this device, but account sync is blocked by Firestore ($code). '
        'Apply the DēGlitch owner rules to sync this setting across devices.',
      );
    }
  }
}
