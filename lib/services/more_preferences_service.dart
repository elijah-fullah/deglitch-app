import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'user_scoped_firestore.dart';

class MorePreferences {
  const MorePreferences({
    this.autoConnect = false,
    this.liteMode = false,
    this.dataSaver = false,
  });

  final bool autoConnect;
  final bool liteMode;
  final bool dataSaver;

  factory MorePreferences.fromMap(Map<String, dynamic>? data) =>
      MorePreferences(
        autoConnect: data?['autoConnect'] is bool
            ? data!['autoConnect'] as bool
            : false,
        liteMode: data?['liteMode'] == true,
        dataSaver: data?['dataSaver'] == true,
      );

  factory MorePreferences.fromJson(String? raw) {
    if (raw == null || raw.isEmpty) return const MorePreferences();
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic>
          ? MorePreferences.fromMap(decoded)
          : const MorePreferences();
    } catch (_) {
      return const MorePreferences();
    }
  }

  Map<String, dynamic> toMap() => {
    'autoConnect': autoConnect,
    'liteMode': liteMode,
    'dataSaver': dataSaver,
    'schemaVersion': 1,
    'updatedAt': FieldValue.serverTimestamp(),
  };

  Map<String, dynamic> toLocalMap() => {
    'autoConnect': autoConnect,
    'liteMode': liteMode,
    'dataSaver': dataSaver,
  };
}

class MorePreferencesSyncException implements Exception {
  const MorePreferencesSyncException(this.message);
  final String message;
  @override
  String toString() => message;
}

class MorePreferencesService {
  MorePreferencesService._();
  static final instance = MorePreferencesService._();

  bool lastLoadUsedLocalFallback = false;
  final StreamController<MorePreferences> _localChanges =
      StreamController<MorePreferences>.broadcast();

  /// Emits same-device preference changes immediately, even when Firestore
  /// account sync is temporarily denied.
  Stream<MorePreferences> get localChanges => _localChanges.stream;

  String get _localKey => 'deglitch_more_preferences_$_currentUid';

  String get _currentUid =>
      FirebaseAuth.instance.currentUser?.uid ?? 'signed_out';

  Future<DocumentReference<Map<String, dynamic>>> _ref() async =>
      (await UserScopedFirestore.instance.currentProfileRef())
          .collection('preferences')
          .doc('app');

  Future<MorePreferences> _loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    return MorePreferences.fromJson(prefs.getString(_localKey));
  }

  Future<void> _saveLocal(MorePreferences value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localKey, jsonEncode(value.toLocalMap()));
  }

  Stream<MorePreferences> watch() async* {
    yield await _loadLocal();
    try {
      final ref = await _ref();
      await for (final snapshot in ref.snapshots()) {
        final value = snapshot.exists
            ? MorePreferences.fromMap(snapshot.data())
            : await _loadLocal();
        await _saveLocal(value);
        yield value;
      }
    } catch (error) {
      lastLoadUsedLocalFallback = true;
      // Preserve the previous UI state instead of propagating a permission
      // error into the screen's full-page error branch.
      debugPrint('More preference sync unavailable; using local cache: $error');
      yield await _loadLocal();
    }
  }

  Future<MorePreferences> load() async {
    // Return the device's saved values immediately. The screen attaches to
    // watch() next, which applies the latest account snapshot when available.
    lastLoadUsedLocalFallback = true;
    return _loadLocal();
  }

  /// Writes the device preference immediately without waiting for Firestore.
  /// Useful for safety-critical actions such as a manual VPN disconnect.
  Future<void> saveLocalOnly(MorePreferences value) async {
    await _saveLocal(value);
    _localChanges.add(value);
  }

  Future<void> syncToAccount(MorePreferences value) async {
    try {
      await (await _ref()).set(value.toMap(), SetOptions(merge: true));
    } catch (error) {
      final code = error is FirebaseException
          ? error.code
          : error.runtimeType.toString();
      throw MorePreferencesSyncException(
        'Saved on this device, but Firestore account sync is unavailable ($code). '
        'Apply the DēGlitch owner rules to enable syncing.',
      );
    }
  }

  Future<void> save(MorePreferences value) async {
    await saveLocalOnly(value);
    await syncToAccount(value);
  }
}
