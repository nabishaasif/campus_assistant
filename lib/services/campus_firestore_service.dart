import 'package:cloud_firestore/cloud_firestore.dart';

class Department {
  const Department({required this.code, required this.name});

  factory Department.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    final code = data['code'];
    final name = data['name'];
    if (code is! String || name is! String) {
      throw FormatException('Department ${document.id} has invalid fields.');
    }
    return Department(code: code, name: name);
  }

  final String code;
  final String name;
}

class CampusCourse {
  const CampusCourse({
    required this.code,
    required this.name,
    required this.credits,
    required this.availableFor,
  });

  factory CampusCourse.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    final code = data['code'];
    final name = data['name'];
    final credits = data['credits'];
    final availableFor = data['availableFor'];
    if (code is! String ||
        name is! String ||
        credits is! num ||
        availableFor is! List ||
        availableFor.any((value) => value is! String)) {
      throw FormatException('Course ${document.id} has invalid fields.');
    }
    return CampusCourse(
      code: code,
      name: name,
      credits: credits.toInt(),
      availableFor: List<String>.from(availableFor),
    );
  }

  final String code;
  final String name;
  final int credits;
  final List<String> availableFor;
}

class CampusFirestoreService {
  CampusFirestoreService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _departments =>
      _firestore.collection('departments');

  CollectionReference<Map<String, dynamic>> get _courses =>
      _firestore.collection('courses');

  CollectionReference<Map<String, dynamic>> get _studentCourses =>
      _firestore.collection('student_courses');

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  Stream<List<Department>> watchDepartments() {
    return _departments
        .orderBy('code')
        .snapshots()
        .map((snapshot) => snapshot.docs.map(Department.fromDocument).toList());
  }

  Stream<List<CampusCourse>> watchCourses() {
    return _courses
        .orderBy('code')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map(CampusCourse.fromDocument).toList(),
        );
  }

  Stream<Map<String, dynamic>?> watchUserProfile(String uid) {
    return _users.doc(uid).snapshots().map((snapshot) => snapshot.data());
  }

  Stream<List<String>> watchStudentCourseCodes(String uid) {
    return _studentCourses
        .where('studentUid', isEqualTo: uid)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((document) {
            final code = document.data()['courseCode'];
            if (code is! String) {
              throw FormatException(
                'Registration ${document.id} has an invalid courseCode.',
              );
            }
            return code;
          }).toList(),
        );
  }

  Future<void> addDepartment({
    required String code,
    required String name,
  }) async {
    final normalizedCode = _normalizeCode(code);
    await _createIfAbsent(_departments.doc(normalizedCode), {
      'code': normalizedCode,
      'name': name.trim(),
    });
  }

  Future<void> deleteDepartment(String code) async {
    final normalizedCode = _normalizeCode(code);
    final courseUse = await _courses
        .where('availableFor', arrayContains: normalizedCode)
        .limit(1)
        .get();
    if (courseUse.docs.isNotEmpty) {
      throw StateError('Remove this department from its courses first.');
    }

    final departmentUsers = await _users
        .where('departmentCode', isEqualTo: normalizedCode)
        .get();
    if (departmentUsers.docs.any(
      (document) => document.data()['role'] == 'student',
    )) {
      throw StateError('Students are still assigned to this department.');
    }
    await _departments.doc(normalizedCode).delete();
  }

  Future<void> addCourse({
    required String code,
    required String name,
    required int credits,
    required List<String> availableFor,
  }) async {
    final normalizedCode = _normalizeCode(code);
    if (availableFor.isEmpty) {
      throw ArgumentError('Choose at least one department for this course.');
    }
    await _createIfAbsent(_courses.doc(normalizedCode), {
      'code': normalizedCode,
      'name': name.trim(),
      'credits': credits,
      'availableFor': availableFor.map(_normalizeCode).toSet().toList(),
    });
  }

  Future<void> deleteCourse(String code) async {
    final normalizedCode = _normalizeCode(code);
    final registrationUse = await _studentCourses
        .where('courseCode', isEqualTo: normalizedCode)
        .limit(1)
        .get();
    if (registrationUse.docs.isNotEmpty) {
      throw StateError('Students are registered for this course.');
    }
    await _courses.doc(normalizedCode).delete();
  }

  Future<void> registerStudentForCourse({
    required String uid,
    required String courseCode,
  }) async {
    final normalizedCode = _normalizeCode(courseCode);
    await _studentCourses.doc('${uid}_$normalizedCode').set({
      'studentUid': uid,
      'courseCode': normalizedCode,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> removeStudentCourse({
    required String uid,
    required String courseCode,
  }) async {
    final normalizedCode = _normalizeCode(courseCode);
    await _studentCourses.doc('${uid}_$normalizedCode').delete();
  }

  String _normalizeCode(String code) {
    final normalized = code.trim().toUpperCase();
    if (normalized.isEmpty || normalized.contains('/')) {
      throw ArgumentError.value(code, 'code', 'Enter a valid code.');
    }
    return normalized;
  }

  Future<void> _createIfAbsent(
    DocumentReference<Map<String, dynamic>> document,
    Map<String, dynamic> data,
  ) {
    return _firestore.runTransaction((transaction) async {
      final existing = await transaction.get(document);
      if (existing.exists) {
        throw StateError('${document.id} already exists.');
      }
      transaction.set(document, data);
    });
  }
}
