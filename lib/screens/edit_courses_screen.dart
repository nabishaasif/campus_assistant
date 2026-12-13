import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/campus_firestore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';

class EditCoursesScreen extends StatefulWidget {
  const EditCoursesScreen({super.key});

  @override
  State<EditCoursesScreen> createState() => _EditCoursesScreenState();
}

class _EditCoursesScreenState extends State<EditCoursesScreen> {
  final _data = CampusFirestoreService();
  String? selectedCode;
  bool _isRegistering = false;
  String? _removingCode;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return AppShell(
      selectedTab: 0,
      selectedDrawerSection: 4,
      showBackButton: true,
      child: uid == null
          ? _message('Sign in to manage your registered courses.')
          : _studentContent(uid),
    );
  }

  Widget _studentContent(String uid) {
    return StreamBuilder<Map<String, dynamic>?>(
      stream: _data.watchUserProfile(uid),
      builder: (context, profileSnapshot) {
        if (profileSnapshot.hasError) {
          return _message(
            'Could not load your profile: ${profileSnapshot.error}',
          );
        }
        if (!profileSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final departmentCode = profileSnapshot.data?['departmentCode'];
        if (departmentCode is! String || departmentCode.isEmpty) {
          return _message('Your profile has no department assigned.');
        }

        return StreamBuilder<List<CampusCourse>>(
          stream: _data.watchCourses(),
          builder: (context, coursesSnapshot) {
            if (coursesSnapshot.hasError) {
              return _message(
                'Could not load courses: ${coursesSnapshot.error}',
              );
            }
            if (!coursesSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final availableCourses = coursesSnapshot.data!
                .where((course) => course.availableFor.contains(departmentCode))
                .toList();

            return StreamBuilder<List<String>>(
              stream: _data.watchStudentCourseCodes(uid),
              builder: (context, registrationsSnapshot) {
                if (registrationsSnapshot.hasError) {
                  return _message(
                    'Could not load your registrations: '
                    '${registrationsSnapshot.error}',
                  );
                }
                if (!registrationsSnapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                return _content(
                  uid,
                  availableCourses,
                  registrationsSnapshot.data!.toSet(),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _content(
    String uid,
    List<CampusCourse> courses,
    Set<String> registeredCodes,
  ) {
    final registeredCourses = courses
        .where((course) => registeredCodes.contains(course.code))
        .toList();
    final availableCourses = courses
        .where((course) => !registeredCodes.contains(course.code))
        .toList();
    final dropdownValue =
        availableCourses.any((course) => course.code == selectedCode)
        ? selectedCode
        : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Row(
            children: [
              Image.asset(
                'assets/comsats_logo_nobg.png',
                width: 32,
                height: 32,
              ),
              const SizedBox(width: 10),
              Text(
                'Edit Courses',
                style: AppTheme.paragraph.copyWith(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Register a New Course',
            style: AppTheme.paragraph.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
          const SizedBox(height: 12),
          _formCard(availableCourses, dropdownValue, uid),
          const SizedBox(height: 24),
          Text(
            'Registered Courses',
            style: AppTheme.paragraph.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
          const SizedBox(height: 12),
          if (registeredCourses.isEmpty)
            const Text('You have not registered for any courses.')
          else
            ...registeredCourses.map((course) => _courseCard(course, uid)),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _formCard(
    List<CampusCourse> availableCourses,
    String? dropdownValue,
    String uid,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Select Course',
            style: AppTheme.paragraph.copyWith(fontSize: 14),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F9),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFC5C8D6)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: dropdownValue,
                isExpanded: true,
                icon: const Icon(Icons.keyboard_arrow_down),
                hint: Text(
                  availableCourses.isEmpty
                      ? 'No eligible courses available'
                      : 'Choose an available course...',
                  style: AppTheme.paragraph.copyWith(color: Colors.black87),
                ),
                items: availableCourses
                    .map(
                      (course) => DropdownMenuItem<String>(
                        value: course.code,
                        child: Text(
                          '${course.code} – ${course.name}',
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.paragraph,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: availableCourses.isEmpty
                    ? null
                    : (value) => setState(() => selectedCode = value),
              ),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: dropdownValue == null || _isRegistering
                  ? null
                  : () => _registerCourse(uid, dropdownValue),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
              ),
              child: _isRegistering
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      'Register Course',
                      style: AppTheme.paragraph.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.white,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _registerCourse(String uid, String courseCode) async {
    setState(() => _isRegistering = true);
    try {
      await _data.registerStudentForCourse(uid: uid, courseCode: courseCode);
      if (mounted) {
        setState(() => selectedCode = null);
        _showMessage('Course registered.');
      }
    } catch (error) {
      _showMessage('Could not register for course: $error');
    } finally {
      if (mounted) setState(() => _isRegistering = false);
    }
  }

  Widget _courseCard(CampusCourse course, String uid) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
      decoration: _cardDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${course.code} • ${course.credits} Credits',
                  style: AppTheme.paragraph.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: AppTheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  course.name,
                  style: AppTheme.paragraph.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove course',
            icon: _removingCode == course.code
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.remove, color: Colors.black54),
            onPressed: _removingCode == null
                ? () => _removeCourse(uid, course.code)
                : null,
          ),
        ],
      ),
    );
  }

  Future<void> _removeCourse(String uid, String courseCode) async {
    setState(() => _removingCode = courseCode);
    try {
      await _data.removeStudentCourse(uid: uid, courseCode: courseCode);
      _showMessage('Course removed.');
    } catch (error) {
      _showMessage('Could not remove course: $error');
    } finally {
      if (mounted) setState(() => _removingCode = null);
    }
  }

  Widget _message(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(message, textAlign: TextAlign.center),
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2)),
      ],
    );
  }
}
