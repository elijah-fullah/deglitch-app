import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

import 'ai_endpoint_config_service.dart';

class SupportReport {
  const SupportReport({
    required this.id,
    required this.category,
    required this.subject,
    required this.description,
    required this.status,
    required this.reporter,
    required this.metadata,
    this.priority = 'normal',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String category;
  final String subject;
  final String description;
  final String status;
  final String priority;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final Map<String, dynamic> reporter;
  final Map<String, dynamic> metadata;

  factory SupportReport.fromJson(Map<String, dynamic> json) {
    return SupportReport(
      id: json['id']?.toString() ?? '',
      category: json['category']?.toString() ?? 'Other',
      subject: json['subject']?.toString() ?? 'Support report',
      description: json['description']?.toString() ?? '',
      status: json['status']?.toString() ?? 'open',
      priority: json['priority']?.toString() ?? 'normal',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
      reporter: _stringMap(json['reporter']),
      metadata: _stringMap(json['metadata']),
    );
  }

  static Map<String, dynamic> _stringMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((key, item) => MapEntry(key.toString(), item));
    }
    return const <String, dynamic>{};
  }
}

class SupportReportPage {
  const SupportReportPage({required this.items, this.nextCursor});

  final List<SupportReport> items;
  final String? nextCursor;
}

class SupportServiceException implements Exception {
  const SupportServiceException(this.message);
  final String message;

  @override
  String toString() => message;
}

class SupportService {
  SupportService._();
  static final instance = SupportService._();

  final _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final AiEndpointConfigService _endpointConfig = AiEndpointConfigService();
  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();

  Stream<QuerySnapshot<Map<String, dynamic>>> watchPublishedFaqs() => _db
      .collection('support_faq')
      .where('published', isEqualTo: true)
      .limit(100)
      .snapshots();

  /// Creates a support ticket using the authenticated API. The server resolves
  /// the user's UID, email, display name and profile details itself; the user
  /// never needs to type those details into the support form.
  Future<void> createTicket({
    required String category,
    required String subject,
    required String description,
  }) async {
    final cleanSubject = subject.trim();
    final cleanDescription = description.trim();
    if (cleanSubject.isEmpty || cleanDescription.length < 10) {
      throw ArgumentError(
        'Enter a subject and a description of at least 10 characters.',
      );
    }
    if (cleanSubject.length > 160 || cleanDescription.length > 6000) {
      throw ArgumentError('Your support request is too long.');
    }

    final response = await _send(
      method: 'POST',
      path: '/v1/support/tickets',
      body: <String, Object?>{
        'category': category.trim().isEmpty ? 'Other' : category.trim(),
        'subject': cleanSubject,
        'description': cleanDescription,
        'metadata': await _collectMetadata(),
      },
    );

    if (response['saved'] != true) {
      throw const SupportServiceException(
        'The support service did not confirm that your report was saved.',
      );
    }
  }

  /// Super-only report list. Authorization is enforced by the API against the
  /// active Firestore role, not by a client-side visibility flag.
  Future<SupportReportPage> fetchAdminReports({
    int limit = 50,
    String? cursor,
  }) async {
    final query = <String, String>{'limit': '$limit'};
    if (cursor != null && cursor.isNotEmpty) query['cursor'] = cursor;
    final response = await _send(
      method: 'GET',
      path: '/v1/support/reports',
      query: query,
    );
    final rawItems = response['items'];
    final items = rawItems is! List
        ? const <SupportReport>[]
        : rawItems
              .whereType<Map>()
              .map(
                (item) => SupportReport.fromJson(
                  item.map((key, value) => MapEntry(key.toString(), value)),
                ),
              )
              .toList(growable: false);
    final next = response['next_cursor']?.toString();
    return SupportReportPage(
      items: items,
      nextCursor: next == null || next.isEmpty ? null : next,
    );
  }

  Future<Map<String, dynamic>> _send({
    required String method,
    required String path,
    Map<String, Object?>? body,
    Map<String, String>? query,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const SupportServiceException(
        'Your session has expired. Sign in again and retry.',
      );
    }

    final token = await user.getIdToken();
    if (token == null || token.trim().isEmpty) {
      throw const SupportServiceException(
        'A secure account session could not be verified.',
      );
    }

    final baseUri = await _endpointConfig.loadForecastApiBaseUri();
    final uri = baseUri.resolve(path).replace(queryParameters: query);
    final client = http.Client();
    try {
      final headers = <String, String>{
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
        if (body != null) 'Content-Type': 'application/json; charset=utf-8',
      };
      final response = method == 'GET'
          ? await client
                .get(uri, headers: headers)
                .timeout(const Duration(seconds: 25))
          : await client
                .post(
                  uri,
                  headers: headers,
                  body: body == null ? null : jsonEncode(body),
                )
                .timeout(const Duration(seconds: 25));

      dynamic decoded;
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        throw const SupportServiceException(
          'The support service returned an unreadable response.',
        );
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final detail = decoded is Map ? decoded['detail'] : null;
        if (response.statusCode == 401) {
          throw const SupportServiceException(
            'Your account session could not be verified. Sign in again.',
          );
        }
        if (response.statusCode == 403) {
          throw const SupportServiceException(
            'This account is not authorized to view support reports.',
          );
        }
        throw SupportServiceException(
          detail is String && detail.isNotEmpty
              ? detail
              : 'The support service returned HTTP ${response.statusCode}.',
        );
      }

      if (decoded is! Map) {
        throw const SupportServiceException(
          'The support service returned an invalid response.',
        );
      }
      return decoded.map((key, value) => MapEntry(key.toString(), value));
    } on SupportServiceException {
      rethrow;
    } on http.ClientException {
      throw const SupportServiceException(
        'Could not reach DēGlitch support. Check your connection and retry.',
      );
    } on TimeoutException {
      throw const SupportServiceException(
        'The support request timed out. Please try again.',
      );
    } finally {
      client.close();
    }
  }

  Future<Map<String, Object?>> _collectMetadata() async {
    final result = <String, Object?>{
      'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
      'os_version': kIsWeb ? 'Browser' : defaultTargetPlatform.name,
      'locale': WidgetsBinding.instance.platformDispatcher.locale
          .toLanguageTag(),
      'timezone': DateTime.now().timeZoneName,
    };

    try {
      final package = await PackageInfo.fromPlatform();
      result['app_version'] = package.version;
      result['app_build'] = package.buildNumber;
    } catch (_) {
      // App version/build are optional where package metadata is unavailable.
    }

    try {
      if (kIsWeb) {
        final info = await _deviceInfo.webBrowserInfo;
        result['device_model'] = info.browserName.name;
        result['manufacturer'] = 'Browser';
        result['os_version'] = defaultTargetPlatform.name;
        if ((info.userAgent ?? '').isNotEmpty) {
          // Keep only a bounded user-agent string; no cookies or page content.
          result['browser'] = info.userAgent!.substring(
            0,
            info.userAgent!.length > 300 ? 300 : info.userAgent!.length,
          );
        }
      } else if (defaultTargetPlatform == TargetPlatform.android) {
        final info = await _deviceInfo.androidInfo;
        final model = '${info.manufacturer} ${info.model}'.trim();
        if (model.isNotEmpty) result['device_model'] = model;
        result['manufacturer'] = info.manufacturer;
        result['os_version'] =
            'Android ${info.version.release} (API ${info.version.sdkInt})';
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        final info = await _deviceInfo.iosInfo;
        result['device_model'] = info.model;
        result['manufacturer'] = 'Apple';
        result['os_version'] = 'iOS ${info.systemVersion}';
      } else if (defaultTargetPlatform == TargetPlatform.macOS) {
        final info = await _deviceInfo.macOsInfo;
        result['device_model'] = info.model;
        result['manufacturer'] = 'Apple';
        result['os_version'] = info.osRelease;
      } else if (defaultTargetPlatform == TargetPlatform.windows) {
        final info = await _deviceInfo.windowsInfo;
        result['os_version'] = info.displayVersion;
        result['device_model'] = info.productName;
      } else if (defaultTargetPlatform == TargetPlatform.linux) {
        final info = await _deviceInfo.linuxInfo;
        result['os_version'] = info.version ?? info.prettyName;
      }
    } catch (_) {
      // Device model and OS detail are optional. The account and report are not.
    }
    return result;
  }
}
