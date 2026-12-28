import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Creates or updates a DēGlitch profile after Firebase Authentication.
///
/// DēGlitch's established users collection uses auto-generated document IDs;
/// the immutable Firebase Authentication UID is stored in each document's
/// `id` field. All lookups therefore use `where('id', isEqualTo: uid)`.
class AuthProfileService {
  AuthProfileService._();

  static final AuthProfileService instance = AuthProfileService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Returns true only when the UID-scoped DēGlitch profile records consent.
  Future<bool> hasAcceptedTerms(User user) async {
    final profiles = await _profilesFor(user);
    if (profiles.docs.length > 1) {
      throw StateError('Multiple DēGlitch profiles exist for this account.');
    }
    if (profiles.docs.isEmpty) return false;
    return profiles.docs.single.data()['acceptedTerms'] == true;
  }

  Future<QuerySnapshot<Map<String, dynamic>>> _profilesFor(User user) {
    return _firestore
        .collection('users')
        .where('id', isEqualTo: user.uid)
        .limit(2)
        .get();
  }

  Future<void> ensureProfile(
    User user, {
    String? firstName,
    String? lastName,
    String? phone,
    String? country,
    String? countryCode,
    String? region,
    bool phoneVerified = false,
    bool? acceptedTerms,
    bool acceptedPhoneVerification = false,
  }) async {
    final profiles = await _profilesFor(user);

    if (profiles.docs.length > 1) {
      throw StateError('Multiple DēGlitch profiles exist for this account.');
    }

    final names = _splitDisplayName(user.displayName);
    final resolvedFirstName = _clean(firstName) ?? names.$1;
    final resolvedLastName = _clean(lastName) ?? names.$2;
    final resolvedPhone = _clean(phone) ?? _clean(user.phoneNumber);
    final users = _firestore.collection('users');

    if (profiles.docs.isEmpty) {
      // IMPORTANT: Do not read users/{uid} to test whether it exists.
      // Firestore rules intentionally allow profile reads only when the stored
      // `id` field belongs to the caller. A missing document cannot satisfy
      // that read rule, so a direct get() here would fail before create.
      // Keep the established auto-generated document-ID structure instead.
      final profileRef = users.doc();
      final now = FieldValue.serverTimestamp();
      final data = <String, dynamic>{
        'id': user.uid,
        'firstName': resolvedFirstName,
        'lastName': resolvedLastName,
        'username': null,
        'email': user.email,
        'emailNormalized': _clean(user.email)?.toLowerCase(),
        'phone': resolvedPhone,
        'pic': user.photoURL,
        'country': _clean(country),
        'countryCode': _clean(countryCode),
        'region': _clean(region),
        'city': null,
        'timezone': null,
        'role': 'user',
        'status': 'active',
        'accountType': 'free',
        'emailVerified': user.emailVerified,
        'phoneVerified': phoneVerified,
        'isDeleted': false,
        'createdAt': now,
        'updatedAt': now,
        'lastLoginAt': now,
        'language': 'en',
        'theme': 'system',
        'liteMode': false,
        'autoConnect': false,
        'killSwitch': false,
        'notificationsEnabled': true,
        'aiRecommendations': false,
        'aiMonitoring': false,
        'phoneVerificationConsent': acceptedPhoneVerification,
      };
      if (acceptedPhoneVerification) {
        data['phoneVerificationConsentAt'] = now;
      }
      if (acceptedTerms == true) {
        data['acceptedTerms'] = true;
        data['termsAcceptedAt'] = now;
      }

      // This is a create (not a read-then-set against a forbidden missing
      // document). The uploaded Firestore create rule validates id/role/status,
      // accountType and isDeleted, all of which are supplied above.
      await profileRef.set(data);
      return;
    }

    final existingProfile = profiles.docs.single;
    final profileRef = existingProfile.reference;
    final existingData = existingProfile.data();

    // The deployed Firestore rules restrict ordinary profile updates to
    // firstName, lastName, phone, country, pic and updatedAt. Do not write
    // email, emailVerified, id, lastLoginAt, role or preference defaults here:
    // those writes would be rejected by the current rules and could overwrite
    // fields managed elsewhere in the application.
    final updates = <String, dynamic>{};

    if (_isBlank(existingData['firstName']) && resolvedFirstName != null) {
      updates['firstName'] = resolvedFirstName;
    }
    if (_isBlank(existingData['lastName']) && resolvedLastName != null) {
      updates['lastName'] = resolvedLastName;
    }
    if (_isBlank(existingData['phone']) && resolvedPhone != null) {
      updates['phone'] = resolvedPhone;
    }
    if (_isBlank(existingData['country']) && _clean(country) != null) {
      updates['country'] = _clean(country);
    }
    if (_isBlank(existingData['pic']) && _clean(user.photoURL) != null) {
      updates['pic'] = user.photoURL;
    }

    if (updates.isNotEmpty) {
      // Current rules require the final profile to have non-empty firstName,
      // lastName and country. Avoid making a partial update that cannot pass.
      final finalFirstName = updates['firstName'] ?? existingData['firstName'];
      final finalLastName = updates['lastName'] ?? existingData['lastName'];
      final finalCountry = updates['country'] ?? existingData['country'];
      final hasRequiredProfileFields =
          finalFirstName is String &&
          finalFirstName.trim().isNotEmpty &&
          finalLastName is String &&
          finalLastName.trim().isNotEmpty &&
          finalCountry is String &&
          finalCountry.trim().isNotEmpty;

      if (hasRequiredProfileFields) {
        updates['updatedAt'] = FieldValue.serverTimestamp();
        await profileRef.update(updates);
      }
    }

    // Consent is stored on existing profiles too. These two narrow updates
    // require the accompanying small Firestore-rules addition supplied with
    // this patch; they only allow changing consent from not-accepted to true.
    if (acceptedTerms == true && existingData['acceptedTerms'] != true) {
      await profileRef.update({
        'acceptedTerms': true,
        'termsAcceptedAt': FieldValue.serverTimestamp(),
      });
    }

    if (acceptedPhoneVerification &&
        existingData['phoneVerificationConsent'] != true) {
      await profileRef.update({
        'phoneVerificationConsent': true,
        'phoneVerificationConsentAt': FieldValue.serverTimestamp(),
      });
    }
  }

  static bool _isBlank(dynamic value) =>
      value == null || (value is String && value.trim().isEmpty);

  static String? _clean(String? value) {
    final cleaned = value?.trim();
    return cleaned == null || cleaned.isEmpty ? null : cleaned;
  }

  static (String?, String?) _splitDisplayName(String? displayName) {
    final cleaned = _clean(displayName);
    if (cleaned == null) return (null, null);
    final pieces = cleaned.split(RegExp(r'\s+'));
    if (pieces.length == 1) return (pieces.first, null);
    return (pieces.first, pieces.skip(1).join(' '));
  }
}
