import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'connectivity_preferences_service.dart';
import 'user_scoped_firestore.dart';

// Resolve persisted Material icon code points to compile-time-known icons.
// Flutter's web icon tree-shaker cannot retain fonts when IconData is created
// dynamically from Firestore/local storage. These are the icons used by the
// network profile UI; unknown/legacy values safely fall back to tune.
final Map<int, IconData> _networkProfileIconsByCodePoint = {
  Icons.home_rounded.codePoint: Icons.home_rounded,
  Icons.school_rounded.codePoint: Icons.school_rounded,
  Icons.signal_cellular_alt_rounded.codePoint:
  Icons.signal_cellular_alt_rounded,
  Icons.flight_takeoff_rounded.codePoint: Icons.flight_takeoff_rounded,
  Icons.sports_esports_rounded.codePoint: Icons.sports_esports_rounded,
  Icons.tune_rounded.codePoint: Icons.tune_rounded,
  Icons.play_circle_outline_rounded.codePoint:
  Icons.play_circle_outline_rounded,
};

IconData _networkProfileIconFromStoredValue(Object? value) {
  if (value is! int) return Icons.tune_rounded;
  return _networkProfileIconsByCodePoint[value] ?? Icons.tune_rounded;
}

class SavedNetworkProfile {
  const SavedNetworkProfile({
    required this.id,
    required this.name,
    required this.activity,
    required this.description,
    required this.networkType,
    required this.icon,
    required this.isDefault,
    this.updatedAt,
    this.lastUsedAt,
  });

  final String id;
  final String name;
  final String activity;
  final String description;
  final String networkType;
  final IconData icon;
  final bool isDefault;
  final DateTime? updatedAt;
  final DateTime? lastUsedAt;

  factory SavedNetworkProfile.fromDoc(
      QueryDocumentSnapshot<Map<String, dynamic>> doc,
      ) {
    final data = doc.data();
    DateTime? date(dynamic value) => value is Timestamp ? value.toDate() : null;
    final codePoint = data['iconCodePoint'];
    return SavedNetworkProfile(
      id: doc.id,
      name: data['name'] as String? ?? 'My profile',
      activity:
      ConnectivityPreferences.allowedActivities.contains(data['activity'])
          ? data['activity'] as String
          : 'Browsing',
      description: data['description'] as String? ?? '',
      networkType: data['networkType'] as String? ?? 'Any available',
      icon: _networkProfileIconFromStoredValue(codePoint),
      isDefault: data['isDefault'] == true,
      updatedAt: date(data['updatedAt']),
      lastUsedAt: date(data['lastUsedAt']),
    );
  }

  Map<String, dynamic> toLocalMap() => {
    'id': id,
    'name': name,
    'activity': activity,
    'description': description,
    'networkType': networkType,
    'iconCodePoint': icon.codePoint,
    'isDefault': isDefault,
    'updatedAt': updatedAt?.toIso8601String(),
    'lastUsedAt': lastUsedAt?.toIso8601String(),
  };

  factory SavedNetworkProfile.fromLocalMap(Map<String, dynamic> data) {
    DateTime? date(dynamic value) =>
        value is String ? DateTime.tryParse(value) : null;
    final codePoint = data['iconCodePoint'];
    final activity = data['activity'];
    return SavedNetworkProfile(
      id: data['id'] as String? ?? '',
      name: data['name'] as String? ?? 'My profile',
      activity: ConnectivityPreferences.allowedActivities.contains(activity)
          ? activity as String
          : 'Browsing',
      description: data['description'] as String? ?? '',
      networkType: data['networkType'] as String? ?? 'Any available',
      icon: _networkProfileIconFromStoredValue(codePoint),
      isDefault: data['isDefault'] == true,
      updatedAt: date(data['updatedAt']),
      lastUsedAt: date(data['lastUsedAt']),
    );
  }
}

class NetworkProfileSyncException implements Exception {
  const NetworkProfileSyncException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// User-owned preference presets. Applying a profile updates saved activity
/// priorities; it does not claim to switch a VPN endpoint.
class NetworkProfileService {
  NetworkProfileService._();
  static final instance = NetworkProfileService._();
  final _users = UserScopedFirestore.instance;

  String get _localKey =>
      'deglitch_network_profiles_${FirebaseAuth.instance.currentUser?.uid ?? 'signed_out'}';

  String get _selectedProfileLocalKey => '${_localKey}_selected_profile';

  /// Restores the user's last applied preference profile. Device storage is
  /// checked first for fast startup; the account preference is the fallback
  /// for a profile selected on another signed-in device.
  Future<String?> loadSelectedProfileId() async {
    final prefs = await SharedPreferences.getInstance();
    final localId = prefs.getString(_selectedProfileLocalKey);
    if (localId != null && localId.trim().isNotEmpty) return localId;

    try {
      final profileRef = await _users.currentProfileRef();
      final snapshot = await profileRef
          .collection('preferences')
          .doc('connectivity')
          .get()
          .timeout(const Duration(seconds: 4));
      final remoteId = snapshot.data()?['selectedNetworkProfileId'];
      if (remoteId is String && remoteId.trim().isNotEmpty) {
        await prefs.setString(_selectedProfileLocalKey, remoteId);
        return remoteId;
      }
    } catch (error) {
      debugPrint('Selected network profile account lookup unavailable: $error');
    }

    final cached = await _loadLocal();
    final recentlyUsed = cached.where((item) => item.lastUsedAt != null).toList()
      ..sort((a, b) => b.lastUsedAt!.compareTo(a.lastUsedAt!));
    if (recentlyUsed.isNotEmpty) return recentlyUsed.first.id;
    final defaults = cached.where((item) => item.isDefault).toList();
    return defaults.isEmpty ? null : defaults.first.id;
  }

  static final StreamController<void> _changes =
      StreamController<void>.broadcast();

  /// Fires when a profile was saved, applied or removed on this device.
  static Stream<void> get changes => _changes.stream;

  /// The device copy only; never waits for the account.
  Future<List<SavedNetworkProfile>> loadCached() => _loadLocal();

  Future<String?> loadCachedSelectedProfileId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_selectedProfileLocalKey);
  }

  Future<List<SavedNetworkProfile>> _loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map(
            (item) => SavedNetworkProfile.fromLocalMap(
          Map<String, dynamic>.from(item),
        ),
      )
          .where((profile) => profile.id.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _saveLocal(List<SavedNetworkProfile> profiles) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      profiles.map((profile) => profile.toLocalMap()).toList(),
    );
    if (prefs.getString(_localKey) == encoded) return;
    await prefs.setString(_localKey, encoded);
    _changes.add(null);
  }

  Stream<List<SavedNetworkProfile>> watch() async* {
    final cached = await _loadLocal();
    try {
      final collection = await _users.currentSubcollection('network_profiles');
      await for (final snapshot
      in collection.orderBy('updatedAt', descending: true).snapshots()) {
        final remoteProfiles = snapshot.docs
            .map(SavedNetworkProfile.fromDoc)
            .toList();

        if (remoteProfiles.isEmpty) {
          // An empty cloud collection must not erase profiles stored locally
          // while offline, before account rules are configured, or during a
          // first-sync race. Use the latest local snapshot, not the stale
          // cache captured before the stream was opened.
          final localProfiles = await _loadLocal();
          if (localProfiles.isNotEmpty) {
            yield localProfiles;
            continue;
          }
        }

        // Keep local-only profiles that could not be synced yet while
        // accepting remote updates for matching IDs.
        final localProfiles = await _loadLocal();
        final remoteIds = remoteProfiles.map((profile) => profile.id).toSet();
        final mergedProfiles = <SavedNetworkProfile>[
          ...remoteProfiles,
          ...localProfiles.where((profile) => !remoteIds.contains(profile.id)),
        ];
        await _saveLocal(mergedProfiles);
        yield mergedProfiles;
      }
    } catch (error) {
      // Stream errors must be caught inside the async generator too; a plain
      // yield* would forward permission-denied to the widget's error handler.
      debugPrint('Network profile sync unavailable; using local cache: $error');
      final latestLocal = await _loadLocal();
      yield latestLocal.isNotEmpty ? latestLocal : cached;
    }
  }

  Future<void> save({
    String? id,
    required String name,
    required String description,
    required String activity,
    required String networkType,
    required IconData icon,
    bool makeDefault = false,
  }) async {
    if (name.trim().isEmpty) throw ArgumentError('Enter a profile name.');
    if (!ConnectivityPreferences.allowedActivities.contains(activity)) {
      throw ArgumentError('Choose a supported activity.');
    }

    final profileId = (id == null || id.isEmpty)
        ? 'profile-${DateTime.now().microsecondsSinceEpoch}'
        : id;
    final old = await _loadLocal();
    final existingProfile = old.where((profile) => profile.id == profileId).toList();
    final saved = SavedNetworkProfile(
      id: profileId,
      name: name.trim(),
      activity: activity,
      description: description.trim(),
      networkType: networkType,
      icon: icon,
      isDefault: makeDefault || old.isEmpty,
      updatedAt: DateTime.now(),
      lastUsedAt: existingProfile.isEmpty ? null : existingProfile.first.lastUsedAt,
    );
    final next =
    old
        .where(
          (profile) =>
      profile.id != profileId &&
          !(makeDefault && profile.isDefault),
    )
        .toList()
      ..add(saved);
    await _saveLocal(next);

    try {
      final collection = await _users.currentSubcollection('network_profiles');
      final ref = collection.doc(profileId);
      final batch = FirebaseFirestore.instance.batch();
      if (makeDefault) {
        final current = await collection
            .where('isDefault', isEqualTo: true)
            .get();
        for (final doc in current.docs) {
          batch.set(doc.reference, {
            'isDefault': false,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
      }
      batch.set(ref, {
        'name': name.trim(),
        'description': description.trim(),
        'activity': activity,
        'networkType': networkType,
        'iconCodePoint': icon.codePoint,
        'isDefault': saved.isDefault,
        'updatedAt': FieldValue.serverTimestamp(),
        'schemaVersion': 2,
      }, SetOptions(merge: true));
      await batch.commit();
    } catch (error) {
      final code = error is FirebaseException
          ? error.code
          : error.runtimeType.toString();
      throw NetworkProfileSyncException(
        'Profile saved on this device, but Firestore account sync was denied ($code). '
            'Merge the DēGlitch network_profiles rules to sync it across devices.',
      );
    }
  }

  Future<void> saveStarterProfiles(List<SavedNetworkProfile> profiles) async {
    for (var index = 0; index < profiles.length; index++) {
      final profile = profiles[index];
      try {
        await save(
          id: profile.id,
          name: profile.name,
          description: profile.description,
          activity: profile.activity,
          networkType: profile.networkType,
          icon: profile.icon,
          makeDefault: profile.isDefault || index == 0,
        );
      } on NetworkProfileSyncException {
        // The local copy is already safely saved; continue seeding the rest.
      }
    }
  }

  Future<void> apply(SavedNetworkProfile profile) async {
    final now = DateTime.now();
    final cached = await _loadLocal();
    final existing = cached.any((item) => item.id == profile.id);
    final localSelection = cached
        .map(
          (item) => item.id == profile.id
          ? SavedNetworkProfile(
        id: item.id,
        name: item.name,
        activity: item.activity,
        description: item.description,
        networkType: item.networkType,
        icon: item.icon,
        isDefault: item.isDefault,
        updatedAt: now,
        lastUsedAt: now,
      )
          : item,
    )
        .toList();
    if (!existing) {
      localSelection.add(
        SavedNetworkProfile(
          id: profile.id,
          name: profile.name,
          activity: profile.activity,
          description: profile.description,
          networkType: profile.networkType,
          icon: profile.icon,
          isDefault: profile.isDefault || localSelection.isEmpty,
          updatedAt: now,
          lastUsedAt: now,
        ),
      );
    }

    // Persist selection and last-used metadata before remote sync. The UI can
    // restore this state on the next page visit even if account sync is offline.
    await _saveLocal(localSelection);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_selectedProfileLocalKey, profile.id);
    _changes.add(null);

    try {
      final collection = await _users.currentSubcollection('network_profiles');
      await collection.doc(profile.id).set({
        'lastUsedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      final userProfile = await _users.currentProfileRef();
      await userProfile.collection('preferences').doc('connectivity').set({
        'selectedNetworkProfileId': profile.id,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (error) {
      debugPrint('Selected network profile saved locally; account sync unavailable: $error');
    }

    final current = await ConnectivityPreferencesService().load();
    await ConnectivityPreferencesService().save(
      current.copyWith(activity: profile.activity),
    );
  }

  Future<void> setDefault(String id) async {
    final current = await _loadLocal();
    final local = current
        .map(
          (profile) => SavedNetworkProfile(
        id: profile.id,
        name: profile.name,
        activity: profile.activity,
        description: profile.description,
        networkType: profile.networkType,
        icon: profile.icon,
        isDefault: profile.id == id,
        updatedAt: DateTime.now(),
        lastUsedAt: profile.lastUsedAt,
      ),
    )
        .toList();
    await _saveLocal(local);
    try {
      final collection = await _users.currentSubcollection('network_profiles');
      final docs = await collection.get();
      final batch = FirebaseFirestore.instance.batch();
      for (final doc in docs.docs) {
        batch.set(doc.reference, {
          'isDefault': doc.id == id,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      await batch.commit();
    } catch (error) {
      final code = error is FirebaseException
          ? error.code
          : error.runtimeType.toString();
      throw NetworkProfileSyncException(
        'Default profile changed on this device, but Firestore sync was denied ($code).',
      );
    }
  }

  Future<void> delete(String id) async {
    final current = await _loadLocal();
    final remaining = current.where((profile) => profile.id != id).toList();
    await _saveLocal(remaining);
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_selectedProfileLocalKey) == id) {
      final defaults = remaining.where((profile) => profile.isDefault).toList();
      final fallback = defaults.isNotEmpty
          ? defaults.first
          : remaining.isEmpty
          ? null
          : remaining.first;
      if (fallback == null) {
        await prefs.remove(_selectedProfileLocalKey);
      } else {
        await prefs.setString(_selectedProfileLocalKey, fallback.id);
      }
    }
    try {
      final collection = await _users.currentSubcollection('network_profiles');
      await collection.doc(id).delete();
    } catch (error) {
      final code = error is FirebaseException
          ? error.code
          : error.runtimeType.toString();
      throw NetworkProfileSyncException(
        'Profile removed on this device, but Firestore sync was denied ($code).',
      );
    }
  }
}
