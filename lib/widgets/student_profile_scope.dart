import 'package:flutter/widgets.dart';

import '../services/student_profile_service.dart';

class StudentProfileScope extends InheritedWidget {
  const StudentProfileScope({
    super.key,
    required this.profile,
    this.isLoading = false,
    this.error,
    required super.child,
  });

  final StudentProfile? profile;
  final bool isLoading;
  final Object? error;

  static StudentProfile? of(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<StudentProfileScope>()
        ?.profile;
  }

  @override
  bool updateShouldNotify(StudentProfileScope oldWidget) {
    return profile != oldWidget.profile ||
        isLoading != oldWidget.isLoading ||
        error != oldWidget.error;
  }
}
