import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter/foundation.dart';

import '../models/student_profile.dart';

export '../models/student_profile.dart';

class StudentProfileService {
  StudentProfileService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  Stream<StudentProfile?> watchProfile(String uid) {
    return _users.doc(uid).snapshots().map((snapshot) {
      final data = snapshot.data();
      return data == null ? null : StudentProfile.fromDocument(uid, data);
    });
  }

  Future<void> saveSemester(String uid, int semester) async {
    if (semester < 1 || semester > 12) {
      throw ArgumentError.value(semester, 'semester', 'Choose 1 to 12.');
    }
    await _users.doc(uid).update({'semester': semester});
  }
}

class LocalProfilePhotoService {
  static const _maxPhotoSizeBytes = 3 * 1024 * 1024;
  static const _photoKeyPrefix = 'profile_photo_';
  static const _imageTypes = {
    'image/jpeg': '.jpg',
    'image/png': '.png',
    'image/webp': '.webp',
    'image/heic': '.heic',
    'image/heif': '.heif',
  };

  static final ValueNotifier<int> photoRevision = ValueNotifier<int>(0);

  Future<void> savePhoto(String uid, XFile file) async {
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty || bytes.length > _maxPhotoSizeBytes) {
      throw ArgumentError('Choose an image smaller than 3 MB.');
    }

    final contentType = file.mimeType ?? _contentType(file.name);
    if (!_imageTypes.containsKey(contentType)) {
      throw ArgumentError('Choose a valid image file.');
    }
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      '$_photoKeyPrefix$uid',
      base64Encode(bytes),
    );
    if (!saved) {
      throw StateError('The profile photo could not be saved on this device.');
    }
    photoRevision.value++;
  }

  Future<Uint8List?> loadPhoto(String uid) async {
    final preferences = await SharedPreferences.getInstance();
    final encodedPhoto = preferences.getString('$_photoKeyPrefix$uid');
    return encodedPhoto == null ? null : base64Decode(encodedPhoto);
  }

  String _contentType(String filename) {
    final lower = filename.toLowerCase();
    for (final entry in _imageTypes.entries) {
      if (lower.endsWith(entry.value) ||
          (entry.key == 'image/jpeg' && lower.endsWith('.jpeg'))) {
        return entry.key;
      }
    }
    throw ArgumentError('Choose a valid image file.');
  }
}
