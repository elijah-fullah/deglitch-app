import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import '../model/user_model.dart';

class UserRepository {
  UserRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  static const Set<String> editableProfileFields = {
    'firstName',
    'lastName',
    'phone',
    'country',
  };

  Future<DocumentSnapshot<Map<String, dynamic>>?> getUserDetails(
    String userId,
  ) async {
    final result = await _firestore
        .collection('users')
        .where('id', isEqualTo: userId)
        .limit(2)
        .get();

    if (result.docs.isEmpty) return null;

    if (result.docs.length > 1) {
      throw StateError('Multiple user profiles were found for this account.');
    }

    return result.docs.first;
  }

  Future<void> updateUserDetails(
    String userId,
    Map<String, dynamic> updates,
  ) async {
    if (updates.isEmpty) {
      throw ArgumentError('No profile changes were provided.');
    }

    final invalidFields = updates.keys
        .where((key) => !editableProfileFields.contains(key))
        .toList();

    if (invalidFields.isNotEmpty) {
      throw ArgumentError(
        'These profile fields cannot be changed: '
        '${invalidFields.join(', ')}',
      );
    }

    final document = await getUserDetails(userId);

    if (document == null || !document.exists) {
      throw StateError('Your user profile could not be found.');
    }

    await document.reference.update({
      ...updates,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}

class AuthController extends GetxController {
  final Rx<UserModel> myUser = UserModel().obs;
  final RxBool isUserLoading = false.obs;
  final RxString userProfileError = ''.obs;

  final UserRepository _userRepository = UserRepository();

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _userSubscription;

  void getUserData() {
    final user = FirebaseAuth.instance.currentUser;

    _userSubscription?.cancel();
    _userSubscription = null;

    if (user == null) {
      myUser.value = UserModel();
      isUserLoading.value = false;
      userProfileError.value = 'You are not signed in.';
      return;
    }

    isUserLoading.value = true;
    userProfileError.value = '';

    _userSubscription = FirebaseFirestore.instance
        .collection('users')
        .where('id', isEqualTo: user.uid)
        .limit(2)
        .snapshots()
        .listen(
          (event) {
            if (event.docs.length > 1) {
              myUser.value = UserModel();
              userProfileError.value =
                  'Multiple profiles were found for this account.';
              isUserLoading.value = false;
              return;
            }

            if (event.docs.isEmpty) {
              myUser.value = UserModel();
              userProfileError.value =
                  'Your account profile could not be found.';
              isUserLoading.value = false;
              return;
            }

            myUser.value = UserModel.fromJson(event.docs.first.data());

            userProfileError.value = '';
            isUserLoading.value = false;
          },
          onError: (Object error) {
            userProfileError.value =
                'Unable to load your account information. Check your connection and retry.';
            isUserLoading.value = false;
          },
        );
  }

  Future<void> updateAccountInformation({
    required String firstName,
    required String lastName,
    required String phone,
    required String country,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw StateError('You must be signed in to update your profile.');
    }

    if (firstName.trim().isEmpty) {
      throw ArgumentError('First name cannot be empty.');
    }

    if (country.trim().isEmpty) {
      throw ArgumentError('Please select your country.');
    }

    await _userRepository.updateUserDetails(user.uid, {
      'firstName': firstName.trim(),
      'lastName': lastName.trim(),
      'phone': phone.trim().isEmpty ? null : phone.trim(),
      'country': country.trim(),
    });

    // The Firestore snapshots subscription refreshes myUser automatically.
  }

  @override
  void onClose() {
    _userSubscription?.cancel();
    super.onClose();
  }
}
