import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Resolves the signed-in user's profile using the immutable Firebase UID
/// stored in `users/{autoDocumentId}.id`.
///
/// DēGlitch retains its established auto-generated user document IDs. Always
/// query by the UID field; do not probe `users/{uid}` with get(), because the
/// Firestore read rules require an existing document whose `id` belongs to
/// the caller. A missing document cannot satisfy that rule.
class UserScopedFirestore {
  UserScopedFirestore._();
  static final UserScopedFirestore instance = UserScopedFirestore._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<DocumentReference<Map<String, dynamic>>> currentProfileRef() async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('You must be signed in.');

    final result = await _firestore
        .collection('users')
        .where('id', isEqualTo: user.uid)
        .limit(2)
        .get();

    if (result.docs.length == 1) return result.docs.single.reference;
    if (result.docs.length > 1) {
      throw StateError('Multiple profiles exist for this account.');
    }

    throw StateError('Your DēGlitch account profile could not be found.');
  }

  Future<CollectionReference<Map<String, dynamic>>> currentSubcollection(
    String name,
  ) async => (await currentProfileRef()).collection(name);
}
