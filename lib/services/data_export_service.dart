import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';

import 'connection_history_service.dart';
import 'device_bridge.dart';
import 'more_preferences_service.dart';
import 'security_privacy_settings_service.dart';
import 'tunnel_options_service.dart';
import 'user_scoped_firestore.dart';

enum DataExportResult { saved, copied, cancelled }

/// Collects everything DēGlitch keeps for the signed-in user. VPN keys and
/// passwords are never included.
class DataExportService {
  DataExportService._();
  static final DataExportService instance = DataExportService._();

  Future<DataExportResult> export() async {
    final text = const JsonEncoder.withIndent('  ').convert(await collect());
    final day = DateTime.now().toIso8601String().split('T').first;
    if (DgDeviceBridge.instance.isAndroid &&
        await DgDeviceBridge.instance.isBlocking() != null) {
      return await DgDeviceBridge.instance.saveTextFile(
            'deglitch-my-data-$day.json',
            text,
          )
          ? DataExportResult.saved
          : DataExportResult.cancelled;
    }
    await Clipboard.setData(ClipboardData(text: text));
    return DataExportResult.copied;
  }

  Future<Map<String, Object?>> collect() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('You must be signed in.');

    final unavailable = <String>[];
    Future<Object?> part(String name, Future<Object?> Function() read) async {
      try {
        return await read().timeout(const Duration(seconds: 15));
      } catch (_) {
        unavailable.add(name);
        return null;
      }
    }

    DocumentReference<Map<String, dynamic>>? profile;
    await part('account', () async {
      profile = await UserScopedFirestore.instance.currentProfileRef();
      return null;
    });
    Future<Object?> document(String name, String path) => part(name, () async {
      final snapshot = await profile!.collection('preferences').doc(path).get();
      return plain(snapshot.data());
    });
    Future<Object?> collection(String name) => part(name, () async {
      final snapshot = await profile!.collection(name).get();
      return [
        for (final record in snapshot.docs)
          {'id': record.id, ...plain(record.data())! as Map<String, Object?>},
      ];
    });

    final cloud = profile == null
        ? null
        : <String, Object?>{
            'profile': await part(
              'profile',
              () async => plain((await profile!.get()).data()),
            ),
            'activityPreferences': await document(
              'activityPreferences',
              'connectivity',
            ),
            'appPreferences': await document('appPreferences', 'app'),
            'securityAndPrivacy': await document(
              'securityAndPrivacy',
              'security_privacy',
            ),
            'connectionHistory': await collection('connection_history'),
            'networkProfiles': await collection('network_profiles'),
            'supportTickets': await collection('support_tickets'),
            'notifications': await collection('notifications'),
          };

    return <String, Object?>{
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'account': {'email': user.email, 'userId': user.uid},
      'savedInYourAccount': cloud,
      'savedOnThisDevice': {
        'connectionHistory': await part(
          'deviceHistory',
          () => ConnectionHistoryService.instance.localSessions(),
        ),
        'appPreferences': await part(
          'devicePreferences',
          () async => (await MorePreferencesService.instance.load()).toLocalMap(),
        ),
        'securityAndPrivacy': await part(
          'deviceSecurity',
          () async => (await SecurityPrivacySettingsService.instance.loadLocal())
              .toLocalMap(),
        ),
        'appsOutsideTheVpn': await part(
          'splitTunneling',
          () => TunnelOptionsService.instance.excludedApps(),
        ),
      },
      'couldNotBeRead': unavailable,
      'notIncluded':
          'Passwords and VPN keys are never exported. To see what the assistant remembers, ask it: "What do you know about me?"',
    };
  }

  /// Firestore values to plain JSON values.
  static Object? plain(Object? value) => switch (value) {
    null || String() || num() || bool() => value,
    final Timestamp time => time.toDate().toUtc().toIso8601String(),
    final DateTime time => time.toUtc().toIso8601String(),
    final Map<Object?, Object?> map => <String, Object?>{
      for (final entry in map.entries) '${entry.key}': plain(entry.value),
    },
    final Iterable<Object?> items => items.map(plain).toList(),
    _ => '$value',
  };
}
