import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'ai_endpoint_config_service.dart';
import 'user_scoped_firestore.dart';

class DgNotification {
  const DgNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.isPersonal,
    required this.isRead,
    this.category = 'General',
  });
  final String id;
  final String title;
  final String body;
  final DateTime? createdAt;
  final bool isPersonal;
  final bool isRead;
  final String category;
}

class DgNotificationFeed {
  const DgNotificationFeed({required this.items, this.hasSyncIssue = false});
  final List<DgNotification> items;
  final bool hasSyncIssue;
}

class NotificationPublishResult {
  const NotificationPublishResult({
    required this.notificationId,
    required this.saved,
    required this.pushSent,
    required this.pushFailed,
    required this.tokenCount,
    this.message,
  });
  final String notificationId;
  final bool saved;
  final int pushSent;
  final int pushFailed;
  final int tokenCount;
  final String? message;
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();
  final _db = FirebaseFirestore.instance;
  final _users = UserScopedFirestore.instance;
  final _auth = FirebaseAuth.instance;

  Stream<DgNotificationFeed> watchNotifications() async* {
    DocumentReference<Map<String, dynamic>> profile;
    try {
      profile = await _users.currentProfileRef();
    } catch (error) {
      // Keep a genuine empty inbox presentation if the account profile cannot
      // currently be resolved. Do not tell the user their internet is offline.
      yield const DgNotificationFeed(items: [], hasSyncIssue: true);
      debugPrint('Notification profile lookup unavailable: $error');
      return;
    }

    final controller = StreamController<DgNotificationFeed>();
    QuerySnapshot<Map<String, dynamic>>? general;
    QuerySnapshot<Map<String, dynamic>>? personal;
    QuerySnapshot<Map<String, dynamic>>? reads;
    var hasGeneral = false;
    var hasPersonal = false;
    var hasReads = false;
    var hasSyncIssue = false;
    var closed = false;

    void emit() {
      if (closed || !hasGeneral || !hasPersonal || !hasReads) return;
      final readIds = <String>{
        for (final doc in reads?.docs ?? const []) doc.id,
      };
      final items = <DgNotification>[];
      for (final doc in general?.docs ?? const []) {
        final data = doc.data();
        items.add(
          DgNotification(
            id: doc.id,
            title: data['title'] as String? ?? 'DēGlitch update',
            body: data['body'] as String? ?? data['message'] as String? ?? '',
            createdAt: _date(data['createdAt']),
            isPersonal: false,
            isRead: readIds.contains(doc.id),
            category: data['category'] as String? ?? 'General',
          ),
        );
      }
      for (final doc in personal?.docs ?? const []) {
        final data = doc.data();
        items.add(
          DgNotification(
            id: doc.id,
            title: data['title'] as String? ?? 'Account update',
            body: data['body'] as String? ?? data['message'] as String? ?? '',
            createdAt: _date(data['createdAt']),
            isPersonal: true,
            isRead: data['readAt'] != null,
            category: data['category'] as String? ?? 'Personal',
          ),
        );
      }
      items.sort(
        (a, b) => (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
            .compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)),
      );
      controller.add(
        DgNotificationFeed(items: items, hasSyncIssue: hasSyncIssue),
      );
    }

    void failed(String source, Object error, int sourceIndex) {
      hasSyncIssue = true;
      if (sourceIndex == 0) hasGeneral = true;
      if (sourceIndex == 1) hasPersonal = true;
      if (sourceIndex == 2) hasReads = true;
      debugPrint('Notification $source feed unavailable: $error');
      emit();
    }

    final subscriptions = <StreamSubscription<dynamic>>[
      _db
          .collection('app_notifications')
          .where('published', isEqualTo: true)
          .limit(100)
          .snapshots()
          .listen((value) {
            general = value;
            hasGeneral = true;
            emit();
          }, onError: (Object error) => failed('general', error, 0)),
      profile
          .collection('notifications')
          .orderBy('createdAt', descending: true)
          .limit(100)
          .snapshots()
          .listen((value) {
            personal = value;
            hasPersonal = true;
            emit();
          }, onError: (Object error) => failed('personal', error, 1)),
      profile.collection('notification_reads').snapshots().listen((value) {
        reads = value;
        hasReads = true;
        emit();
      }, onError: (Object error) => failed('read-state', error, 2)),
    ];

    try {
      yield* controller.stream;
    } finally {
      closed = true;
      for (final subscription in subscriptions) {
        await subscription.cancel();
      }
      await controller.close();
    }
  }

  Future<void> markRead(DgNotification notification) async {
    final profile = await _users.currentProfileRef();
    if (notification.isPersonal) {
      await profile.collection('notifications').doc(notification.id).set({
        'readAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } else {
      await profile.collection('notification_reads').doc(notification.id).set({
        'notificationId': notification.id,
        'readAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
  }

  /// Calls the trusted API. The mobile app never holds Firebase Admin
  /// credentials and is not allowed to send FCM messages directly.
  Future<NotificationPublishResult> publish({
    required String title,
    required String body,
    required String category,
    required bool sendToAll,
    String? recipientUid,
  }) async {
    if (title.trim().isEmpty || body.trim().isEmpty) {
      throw ArgumentError('Enter a notification title and message.');
    }
    final user = _auth.currentUser;
    if (user == null)
      throw StateError('Sign in again to publish a notification.');
    final token = await user.getIdToken();
    if (token == null || token.isEmpty)
      throw StateError('A Firebase ID token could not be obtained.');

    final baseUri = await AiEndpointConfigService().loadForecastApiBaseUri();
    final client = http.Client();
    try {
      final response = await client
          .post(
            baseUri.resolve('/v1/notifications/publish'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json; charset=utf-8',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'title': title.trim(),
              'body': body.trim(),
              'category': category,
              'audience': sendToAll ? 'all' : 'personal',
              if (!sendToAll) 'recipient_uid': recipientUid?.trim(),
            }),
          )
          .timeout(const Duration(seconds: 30));
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Invalid notification API response.');
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final detail = decoded['detail'] as String? ?? '';
        if (response.statusCode == 404 && detail == 'Not Found') {
          throw StateError(
            'The notification API is not deployed on the configured server yet (HTTP 404: /v1/notifications/publish).',
          );
        }
        if (response.statusCode == 401) {
          throw StateError(
            'Your Firebase sign-in token was rejected. Sign out and sign in again.',
          );
        }
        if (response.statusCode == 403) {
          throw StateError(
            'This account is not authorized to publish notifications. Check its active Super role.',
          );
        }
        if (response.statusCode == 503) {
          throw StateError(
            detail.isEmpty
                ? 'The notification API cannot access Firebase Admin or its server credentials.'
                : detail,
          );
        }
        throw StateError(
          detail.isEmpty
              ? 'Notification API returned HTTP ${response.statusCode}.'
              : detail,
        );
      }
      return NotificationPublishResult(
        notificationId: decoded['notification_id'] as String? ?? '',
        saved: decoded['saved'] == true,
        pushSent: (decoded['push_sent'] as num?)?.toInt() ?? 0,
        pushFailed: (decoded['push_failed'] as num?)?.toInt() ?? 0,
        tokenCount: (decoded['token_count'] as num?)?.toInt() ?? 0,
        message: decoded['message'] as String?,
      );
    } on http.ClientException {
      throw StateError('The DēGlitch notification service cannot be reached.');
    } on TimeoutException {
      throw StateError('The notification request timed out. Please try again.');
    } finally {
      client.close();
    }
  }

  static DateTime? _date(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
