import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  String? id;

  // Personal Information
  String? firstName;
  String? lastName;
  String? username;
  String? phone;
  String? email;
  String? pic;

  // Location Information
  String? country;
  String? countryCode;
  String? region;
  String? city;
  String? timezone;

  // Account Information
  String? role;
  String? status;
  String? accountType;

  bool emailVerified;
  bool phoneVerified;
  bool phoneVerificationConsent;
  DateTime? phoneVerificationConsentAt;
  bool isDeleted;

  DateTime? createdAt;
  DateTime? updatedAt;
  DateTime? lastLoginAt;

  // Application Preferences
  String? language;
  String? theme;

  bool liteMode;
  bool autoConnect;
  bool killSwitch;
  bool notificationsEnabled;

  // AI Preferences
  bool aiRecommendations;
  bool aiMonitoring;

  UserModel({
    this.id,

    // Personal
    this.firstName,
    this.lastName,
    this.username,
    this.phone,
    this.email,
    this.pic,

    // Location
    this.country,
    this.countryCode,
    this.region,
    this.city,
    this.timezone,

    // Account
    this.role = 'user',
    this.status = 'active',
    this.accountType = 'free',

    this.emailVerified = false,
    this.phoneVerified = false,
    this.phoneVerificationConsent = false,
    this.phoneVerificationConsentAt,
    this.isDeleted = false,

    this.createdAt,
    this.updatedAt,
    this.lastLoginAt,

    // Preferences
    this.language = 'en',
    this.theme = 'system',

    this.liteMode = false,
    this.autoConnect = false,
    this.killSwitch = false,
    this.notificationsEnabled = true,

    // AI
    this.aiRecommendations = false,
    this.aiMonitoring = false,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'],

      firstName: json['firstName'],
      lastName: json['lastName'],
      username: json['username'],
      phone: json['phone'],
      email: json['email'],
      pic: json['pic'],

      country: json['country'],
      countryCode: json['countryCode'],
      region: json['region'],
      city: json['city'],
      timezone: json['timezone'],

      role: json['role'] ?? 'user',
      status: json['status'] ?? 'active',
      accountType: json['accountType'] ?? 'free',

      emailVerified: json['emailVerified'] ?? false,
      phoneVerified: json['phoneVerified'] ?? false,
      phoneVerificationConsent: json['phoneVerificationConsent'] == true,
      phoneVerificationConsentAt: _parseDate(json['phoneVerificationConsentAt']),
      isDeleted: json['isDeleted'] ?? false,

      createdAt: _parseDate(json['createdAt']),
      updatedAt: _parseDate(json['updatedAt']),
      lastLoginAt: _parseDate(json['lastLoginAt']),

      language: json['language'] ?? 'en',
      theme: json['theme'] ?? 'system',

      liteMode: json['liteMode'] ?? false,
      autoConnect: json['autoConnect'] ?? false,
      killSwitch: json['killSwitch'] ?? false,
      notificationsEnabled: json['notificationsEnabled'] ?? true,

      aiRecommendations: json['aiRecommendations'] == true,
      aiMonitoring: json['aiMonitoring'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,

      'firstName': firstName,
      'lastName': lastName,
      'username': username,
      'phone': phone,
      'email': email,
      'pic': pic,

      'country': country,
      'countryCode': countryCode,
      'region': region,
      'city': city,
      'timezone': timezone,

      'role': role,
      'status': status,
      'accountType': accountType,

      'emailVerified': emailVerified,
      'phoneVerified': phoneVerified,
      'phoneVerificationConsent': phoneVerificationConsent,
      'phoneVerificationConsentAt': phoneVerificationConsentAt?.toIso8601String(),
      'isDeleted': isDeleted,

      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'lastLoginAt': lastLoginAt?.toIso8601String(),

      'language': language,
      'theme': theme,

      'liteMode': liteMode,
      'autoConnect': autoConnect,
      'killSwitch': killSwitch,
      'notificationsEnabled': notificationsEnabled,

      'aiRecommendations': aiRecommendations,
      'aiMonitoring': aiMonitoring,
    };
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    if (value is String) {
      return DateTime.tryParse(value);
    }

    return null;
  }
}
