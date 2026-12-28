import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'user_scoped_firestore.dart';

class ProfilePhotoService {
  ProfilePhotoService._();
  static final instance = ProfilePhotoService._();

  final ImagePicker _picker = ImagePicker();
  static const int _maxBytes = 5 * 1024 * 1024;

  Future<String?> chooseAndSaveProfilePhoto() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('You must be signed in.');

    final XFile? selected = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 86,
      maxWidth: 1600,
      maxHeight: 1600,
    );
    if (selected == null) return null;

    final Uint8List bytes = await selected.readAsBytes();
    if (bytes.isEmpty) throw StateError('The selected image is empty.');
    if (bytes.length > _maxBytes) {
      throw StateError('Choose an image smaller than 5 MB.');
    }

    final contentType = _safeImageMime(selected.mimeType);
    final reference = FirebaseStorage.instance.ref().child(
      'users/${user.uid}/profile/avatar',
    );

    await reference.putData(
      bytes,
      SettableMetadata(
        contentType: contentType,
        cacheControl: 'private,max-age=3600',
        customMetadata: {'ownerUid': user.uid},
      ),
    );
    final downloadUrl = await reference.getDownloadURL();

    final profileRef = await UserScopedFirestore.instance.currentProfileRef();
    await profileRef.update({
      'pic': downloadUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return downloadUrl;
  }

  String _safeImageMime(String? value) {
    final mime = (value ?? 'image/jpeg').toLowerCase().trim();
    const allowed = {
      'image/jpeg',
      'image/png',
      'image/webp',
      'image/heic',
      'image/heif',
    };
    if (!allowed.contains(mime)) {
      throw StateError('Choose a JPEG, PNG, WEBP or HEIC image.');
    }
    return mime;
  }
}
