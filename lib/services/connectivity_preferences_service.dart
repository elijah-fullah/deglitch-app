import 'dart:async';
import 'package:flutter/foundation.dart';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'user_scoped_firestore.dart';

class ConnectivityPreferences {
  const ConnectivityPreferences({
    this.activity = 'Gaming',
    this.activityWasDeclared = false,
    this.preferLowLatency = true,
    this.preferStability = true,
    this.allowBackgroundChecks = false,
    this.adaptiveRecommendations = true,
  });

  static const int schemaVersion = 1;
  static const Set<String> allowedActivities = {
    'Gaming',
    'Video Call',
    'Streaming',
    'Studying',
    'Development',
    'Browsing',
    'Travel',
    'Custom',
  };

  final String activity;

  /// True only when an activity was explicitly saved or selected by the user.
  /// This prevents default values such as 'Gaming' from being mistaken for
  /// a user-declared activity preference.
  final bool activityWasDeclared;

  final bool preferLowLatency;
  final bool preferStability;
  final bool allowBackgroundChecks;
  final bool adaptiveRecommendations;

  factory ConnectivityPreferences.fromMap(Map<String, dynamic>? data) {
    if (data == null) return const ConnectivityPreferences();
    final activity = data['activity'];
    final validActivity =
        activity is String && allowedActivities.contains(activity);
    final declaredValue = data['activityWasDeclared'];

    return ConnectivityPreferences(
      activity: validActivity ? activity : 'Gaming',
      // Older versions did not store this flag. A valid activity value in
      // an existing saved preference document therefore counts as declared.
      activityWasDeclared: declaredValue is bool
          ? declaredValue
          : validActivity,
      preferLowLatency: data['preferLowLatency'] is bool
          ? data['preferLowLatency'] as bool
          : true,
      preferStability: data['preferStability'] is bool
          ? data['preferStability'] as bool
          : true,
      allowBackgroundChecks: data['allowBackgroundChecks'] is bool
          ? data['allowBackgroundChecks'] as bool
          : false,
      adaptiveRecommendations: data['adaptiveRecommendations'] is bool
          ? data['adaptiveRecommendations'] as bool
          : true,
    );
  }

  factory ConnectivityPreferences.fromJson(String? raw) {
    if (raw == null || raw.isEmpty) return const ConnectivityPreferences();
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic>
          ? ConnectivityPreferences.fromMap(decoded)
          : const ConnectivityPreferences();
    } catch (_) {
      return const ConnectivityPreferences();
    }
  }

  ConnectivityPreferences copyWith({
    String? activity,
    bool? activityWasDeclared,
    bool? preferLowLatency,
    bool? preferStability,
    bool? allowBackgroundChecks,
    bool? adaptiveRecommendations,
  }) {
    return ConnectivityPreferences(
      activity: activity ?? this.activity,
      activityWasDeclared: activityWasDeclared ?? this.activityWasDeclared,
      preferLowLatency: preferLowLatency ?? this.preferLowLatency,
      preferStability: preferStability ?? this.preferStability,
      allowBackgroundChecks:
          allowBackgroundChecks ?? this.allowBackgroundChecks,
      adaptiveRecommendations:
          adaptiveRecommendations ?? this.adaptiveRecommendations,
    );
  }

  Map<String, dynamic> toMap() => {
    'schemaVersion': schemaVersion,
    'activity': activity,
    'activityWasDeclared': activityWasDeclared,
    'preferLowLatency': preferLowLatency,
    'preferStability': preferStability,
    'allowBackgroundChecks': allowBackgroundChecks,
    'adaptiveRecommendations': adaptiveRecommendations,
  };
}

class ConnectivityPreferencesSyncException implements Exception {
  const ConnectivityPreferencesSyncException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ConnectivityPreferencesService {
  static final ConnectivityPreferencesService instance = ConnectivityPreferencesService();

  ConnectivityPreferencesService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  bool lastLoadUsedLocalFallback = false;

  String get _localKey {
    final uid = _auth.currentUser?.uid ?? 'signed_out';
    return 'deglitch_connectivity_preferences_$uid';
  }

  Future<ConnectivityPreferences> _loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    return ConnectivityPreferences.fromJson(prefs.getString(_localKey));
  }

  static final StreamController<void> _changes =
      StreamController<void>.broadcast();

  /// Fires when the saved activity or priorities on this device changed.
  static Stream<void> get changes => _changes.stream;

  Future<void> _saveLocal(ConnectivityPreferences value) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(value.toMap());
    if (prefs.getString(_localKey) == encoded) return;
    await prefs.setString(_localKey, encoded);
    _changes.add(null);
  }

  /// The device copy only; never waits for the account.
  Future<ConnectivityPreferences> loadCached() => _loadLocal();

  Future<DocumentReference<Map<String, dynamic>>> _getUserProfileReference() =>
      UserScopedFirestore.instance.currentProfileRef();

  Stream<ConnectivityPreferences> watch() async* {
    final cached = await _loadLocal();
    yield cached;
    try {
      final profile = await _getUserProfileReference();
      final reference = profile.collection('preferences').doc('connectivity');
      await for (final snapshot in reference.snapshots()) {
        final value = snapshot.exists
            ? ConnectivityPreferences.fromMap(snapshot.data())
            : cached;
        await _saveLocal(value);
        lastLoadUsedLocalFallback = false;
        yield value;
      }
    } catch (error) {
      lastLoadUsedLocalFallback = true;
      debugPrint(
        'Activity preference account sync unavailable; using local value: $error',
      );
      yield cached;
    }
  }

  Future<ConnectivityPreferences> load() async {
    // Use the device copy as a fast fallback, then refresh once from the
    // account if it is reachable. Long Firestore waits never block callers.
    final cached = await _loadLocal();
    lastLoadUsedLocalFallback = true;
    try {
      final profile = await _getUserProfileReference().timeout(
        const Duration(seconds: 4),
      );
      final snapshot = await profile
          .collection('preferences')
          .doc('connectivity')
          .get()
          .timeout(const Duration(seconds: 4));
      if (snapshot.exists) {
        final value = ConnectivityPreferences.fromMap(snapshot.data());
        await _saveLocal(value);
        lastLoadUsedLocalFallback = false;
        return value;
      }
    } catch (error) {
      debugPrint('Activity preferences using local fallback: $error');
    }
    return cached;
  }

  Future<void> save(ConnectivityPreferences preferences) async {
    if (!ConnectivityPreferences.allowedActivities.contains(
      preferences.activity,
    )) {
      throw ArgumentError('Unsupported activity profile.');
    }

    // Calling save represents an explicit user action (Activity Preferences
    // save or applying a saved network profile), so persist the declaration.
    final savedPreferences = preferences.copyWith(activityWasDeclared: true);

    // Save locally first so a temporary Firestore rules/network issue never
    // discards the selection the user just made.
    await _saveLocal(savedPreferences);
    try {
      final profile = await _getUserProfileReference();
      await profile.collection('preferences').doc('connectivity').set({
        ...savedPreferences.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (error) {
      final code = error is FirebaseException
          ? error.code
          : error.runtimeType.toString();
      throw ConnectivityPreferencesSyncException(
        'Saved on this device, but account sync was denied by Firestore ($code). '
        'Merge the DēGlitch owner rules before expecting cross-device sync.',
      );
    }
  }
}
