import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:campus_assistant/services/student_profile_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('saves profile photos locally and keeps each user separate', () async {
    final service = LocalProfilePhotoService();
    final photo = Uint8List.fromList([1, 2, 3, 4]);
    final file = XFile.fromData(
      photo,
      name: 'profile.jpg',
      mimeType: 'image/jpeg',
    );

    await service.savePhoto('student-a', file);

    expect(await service.loadPhoto('student-a'), orderedEquals(photo));
    expect(await service.loadPhoto('student-b'), isNull);
  });

  test('rejects unsupported image types without saving them', () async {
    final service = LocalProfilePhotoService();
    final file = XFile.fromData(
      Uint8List.fromList([1, 2, 3]),
      name: 'profile.svg',
      mimeType: 'image/svg+xml',
    );

    await expectLater(
      service.savePhoto('student-a', file),
      throwsArgumentError,
    );
    expect(await service.loadPhoto('student-a'), isNull);
  });

  test('parses cafe manager profiles for role-based routing', () {
    final profile = StudentProfile.fromDocument('manager-uid', {
      'name': 'New Cafe',
      'email': 'newcafe@example.com',
      'role': 'newcafemanager',
    });

    expect(profile.role, 'newcafemanager');
    expect(profile.name, 'New Cafe');
  });
}
