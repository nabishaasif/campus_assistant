class StudentProfile {
  const StudentProfile({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.studentId,
    this.departmentCode,
    this.semester,
  });

  factory StudentProfile.fromDocument(String uid, Map<String, dynamic> data) {
    final role = data['role'];
    if (role is! String ||
        ![
          'admin',
          'student',
          'newcafemanager',
          'oldcafemanager',
          'desicafemanager',
        ].contains(role)) {
      throw FormatException('User $uid has an invalid role.');
    }

    final rawSemester = data['semester'];
    if (rawSemester != null && rawSemester is! int) {
      throw FormatException('User $uid has an invalid semester.');
    }

    return StudentProfile(
      uid: uid,
      name: data['name'] is String ? data['name'] as String : 'Student',
      email: data['email'] is String ? data['email'] as String : '',
      role: role,
      studentId: data['studentId'] is String
          ? data['studentId'] as String
          : null,
      departmentCode: data['departmentCode'] is String
          ? data['departmentCode'] as String
          : null,
      semester: rawSemester as int?,
    );
  }

  final String uid;
  final String name;
  final String email;
  final String role;
  final String? studentId;
  final String? departmentCode;
  final int? semester;
}
