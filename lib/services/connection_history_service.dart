import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../model/de_glitch_server.dart';
import 'connectivity_preferences_service.dart';
import 'security_privacy_settings_service.dart';
import 'user_scoped_firestore.dart';

/// Stores real tunnel lifecycle events under the signed-in user's profile.
class ConnectionHistoryService {
  ConnectionHistoryService._();
  static final ConnectionHistoryService instance = ConnectionHistoryService._();
  final _users = UserScopedFirestore.instance;
  final StreamController<void> _localChanges =
      StreamController<void>.broadcast();

  /// Emits after a real local tunnel-history record/counter changes.
  Stream<void> get localChanges => _localChanges.stream;

  String get _localKey =>
      'deglitch_connection_history_${FirebaseAuth.instance.currentUser?.uid ?? 'signed_out'}';

  Future<List<Map<String, dynamic>>> _readLocal() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_localKey);
    if (raw == null || raw.isEmpty) return <Map<String, dynamic>>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <Map<String, dynamic>>[];
      return decoded
          .whereType<Map>()
          .map((value) => Map<String, dynamic>.from(value))
          .toList();
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }

  Future<void> _writeLocal(List<Map<String, dynamic>> rows) async {
    final preferences = await SharedPreferences.getInstance();
    rows.sort(
      (a, b) => (b['startedAt'] as String? ?? '').compareTo(
        a['startedAt'] as String? ?? '',
      ),
    );
    await preferences.setString(_localKey, jsonEncode(rows.take(100).toList()));
    _localChanges.add(null);
  }

  Future<void> startSession(DeGlitchServer server) async {
    var activity = 'Not recorded';
    try {
      activity = (await ConnectivityPreferencesService().load()).activity;
    } catch (_) {
      // A preference-read failure must not prevent a real tunnel session from
      // being recorded. The history row will truthfully say Not recorded.
    }

    final now = DateTime.now().toUtc();
    final localRows = await _readLocal();
    final existingLocal = localRows.any(
      (row) => row['status'] == 'active' && row['serverId'] == server.id,
    );
    if (!existingLocal) {
      // If a prior process left another profile marked active, close that
      // stale local row before creating the new real tunnel session.
      for (final row in localRows.where((row) => row['status'] == 'active')) {
        final started = DateTime.tryParse(row['startedAt'] as String? ?? '');
        row['status'] = 'issue';
        if (started != null) {
          row['durationSeconds'] = now
              .difference(started)
              .inSeconds
              .clamp(0, 1 << 31);
        }
      }
      localRows.add({
        'id': 'local-${now.microsecondsSinceEpoch}',
        'serverId': server.id,
        'serverName': server.name,
        'country': server.country,
        'flag': server.flag,
        'startedAt': now.toIso8601String(),
        'durationSeconds': 0,
        'activity': activity,
        'status': 'active',
        'bytesReceived': 0,
        'bytesSent': 0,
      });
      await _writeLocal(localRows);
    }

    final profile = await _users.currentProfileRef();
    // Close any stale active session first. This also makes app restarts safe.
    final active = await profile
        .collection('connection_history')
        .where('status', isEqualTo: 'active')
        .limit(10)
        .get();
    if (active.docs.any((doc) => doc.data()['serverId'] == server.id)) {
      return;
    }
    for (final doc in active.docs) {
      await doc.reference.set({
        'status': 'interrupted',
        'endedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    await profile.collection('connection_history').add({
      'serverId': server.id,
      'serverName': server.name,
      'country': server.country,
      'flag': server.flag,
      'activity': activity,
      'startedAt': FieldValue.serverTimestamp(),
      'startedAtClient': now,
      'status': 'active',
      'bytesReceived': 0,
      'bytesSent': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Refreshes the active record with the latest native tunnel counters.
  /// The caller should throttle this to a modest interval (for example 30s).
  Future<void> updateActiveSession({
    required int bytesReceived,
    required int bytesSent,
  }) async {
    final localRows = await _readLocal();
    final now = DateTime.now().toUtc();
    for (final row in localRows.where((row) => row['status'] == 'active')) {
      final started = DateTime.tryParse(row['startedAt'] as String? ?? '');
      row['bytesReceived'] = bytesReceived;
      row['bytesSent'] = bytesSent;
      if (started != null) {
        row['durationSeconds'] = now
            .difference(started)
            .inSeconds
            .clamp(0, 1 << 31);
      }
    }
    await _writeLocal(localRows);

    final profile = await _users.currentProfileRef();
    final active = await profile
        .collection('connection_history')
        .where('status', isEqualTo: 'active')
        .limit(10)
        .get();
    if (active.docs.isEmpty) return;
    final batch = FirebaseFirestore.instance.batch();
    for (final doc in active.docs) {
      final data = doc.data();
      final start = _date(data['startedAt']) ?? _date(data['startedAtClient']);
      final duration = start == null
          ? null
          : DateTime.now().difference(start).inSeconds;
      batch.set(doc.reference, {
        'bytesReceived': bytesReceived,
        'bytesSent': bytesSent,
        if (duration != null && duration >= 0) 'durationSeconds': duration,
        'lastObservedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    await batch.commit();
  }

  Future<void> finishActiveSession({
    required bool successful,
    int? bytesReceived,
    int? bytesSent,
  }) async {
    final localRows = await _readLocal();
    final now = DateTime.now().toUtc();
    for (final row in localRows.where((row) => row['status'] == 'active')) {
      final started = DateTime.tryParse(row['startedAt'] as String? ?? '');
      row['status'] = successful ? 'successful' : 'issue';
      if (started != null) {
        row['durationSeconds'] = now
            .difference(started)
            .inSeconds
            .clamp(0, 1 << 31);
      }
      if (bytesReceived != null) row['bytesReceived'] = bytesReceived;
      if (bytesSent != null) row['bytesSent'] = bytesSent;
    }
    await _writeLocal(localRows);

    final profile = await _users.currentProfileRef();
    final active = await profile
        .collection('connection_history')
        .where('status', isEqualTo: 'active')
        .limit(10)
        .get();
    for (final doc in active.docs) {
      final data = doc.data();
      final start = _date(data['startedAt']) ?? _date(data['startedAtClient']);
      final duration = start == null
          ? null
          : DateTime.now().difference(start).inSeconds;
      await doc.reference.set({
        'status': successful ? 'completed' : 'interrupted',
        'endedAt': FieldValue.serverTimestamp(),
        if (duration != null && duration >= 0) 'durationSeconds': duration,
        if (bytesReceived != null) 'bytesReceived': bytesReceived,
        if (bytesSent != null) 'bytesSent': bytesSent,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watch() async* {
    final profile = await _users.currentProfileRef();
    yield* profile
        .collection('connection_history')
        .orderBy('startedAt', descending: true)
        .limit(100)
        .snapshots();
  }

  /// Returns distinct profile IDs ordered by the user's real connection
  /// activity. This drives the Servers screen's Recently Used/Favorites tab
  /// and syncs across the user's signed-in devices.
  Stream<List<String>> watchRecentlyUsedServerIds() {
    late StreamController<List<String>> controller;
    StreamSubscription<void>? localSubscription;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? remoteSubscription;

    Future<List<String>> readLocalIds() async {
      final rows = await _readLocal();
      final ids = <String>[];
      for (final row in rows) {
        final id = row['serverId'];
        if (id is String && DeGlitchServerCatalogue.containsId(id)) {
          final canonicalId = DeGlitchServerCatalogue.canonicalId(id);
          if (!ids.contains(canonicalId)) ids.add(canonicalId);
        }
      }
      return ids;
    }

    Future<void> start() async {
      final initialIds = await readLocalIds();
      if (controller.isClosed) return;
      controller.add(initialIds);
      localSubscription = _localChanges.stream.listen((_) async {
        final ids = await readLocalIds();
        if (!controller.isClosed) controller.add(ids);
      });

      try {
        final profile = await _users.currentProfileRef();
        if (controller.isClosed) return;
        remoteSubscription = profile
            .collection('connection_history')
            .orderBy('startedAt', descending: true)
            .limit(100)
            .snapshots()
            .listen(
              (snapshot) async {
                final ids = <String>[];
                for (final document in snapshot.docs) {
                  final id = document.data()['serverId'];
                  if (id is String && DeGlitchServerCatalogue.containsId(id)) {
                    final canonicalId = DeGlitchServerCatalogue.canonicalId(id);
                    if (!ids.contains(canonicalId)) ids.add(canonicalId);
                  }
                }
                // Keep real local sessions in the list if account write permissions
                // are being repaired; cloud history adds cross-device usage.
                for (final id in await readLocalIds()) {
                  if (!ids.contains(id)) ids.add(id);
                }
                if (!controller.isClosed) controller.add(ids);
              },
              onError: (Object error) async {
                debugPrint(
                  'Recently used server account sync unavailable: $error',
                );
                if (!controller.isClosed) controller.add(await readLocalIds());
              },
            );
      } catch (error) {
        debugPrint(
          'Recently used server sync unavailable; retaining local usage: $error',
        );
        final ids = await readLocalIds();
        if (!controller.isClosed) controller.add(ids);
      }
    }

    controller = StreamController<List<String>>(
      onListen: () => unawaited(start()),
      onCancel: () async {
        await localSubscription?.cancel();
        await remoteSubscription?.cancel();
      },
    );
    return controller.stream;
  }

  static const Duration retention = Duration(days: 30);

  /// Deletes sessions older than 30 days when the user has asked for that.
  Future<int> applyRetention() async {
    final settings = await SecurityPrivacySettingsService.instance.loadLocal();
    if (!settings.clearHistoryAfterThirtyDays) return 0;
    return deleteOlderThan(retention);
  }

  /// Never deletes a session that is still active.
  Future<int> deleteOlderThan(Duration age) async {
    final cutoff = DateTime.now().toUtc().subtract(age);
    final rows = await _readLocal();
    final kept = rows.where((row) {
      if (row['status'] == 'active') return true;
      final started = DateTime.tryParse(row['startedAt'] as String? ?? '');
      return started == null || !started.isBefore(cutoff);
    }).toList();
    if (kept.length != rows.length) await _writeLocal(kept);

    var removed = 0;
    final collection = (await _users.currentProfileRef()).collection(
      'connection_history',
    );
    while (true) {
      final records = await collection
          .where('startedAt', isLessThan: Timestamp.fromDate(cutoff))
          .limit(300)
          .get();
      final old = records.docs
          .where((record) => record.data()['status'] != 'active')
          .toList();
      if (old.isEmpty) break;
      final batch = FirebaseFirestore.instance.batch();
      for (final record in old) {
        batch.delete(record.reference);
      }
      await batch.commit();
      removed += old.length;
      if (records.docs.length < 300) break;
    }
    return removed;
  }

  /// Sessions stored on this device, for the user's data export.
  Future<List<Map<String, dynamic>>> localSessions() => _readLocal();

  Future<void> clear() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_localKey);
    _localChanges.add(null);
    final collection = (await _users.currentProfileRef()).collection(
      'connection_history',
    );
    while (true) {
      final records = await collection.limit(400).get();
      if (records.docs.isEmpty) break;
      final batch = FirebaseFirestore.instance.batch();
      for (final record in records.docs) {
        batch.delete(record.reference);
      }
      await batch.commit();
      if (records.docs.length < 400) break;
    }
  }

  static DateTime? _date(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
