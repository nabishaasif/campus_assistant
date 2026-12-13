import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../navigation/app_navigation.dart';
import '../services/campus_firestore_service.dart';
import '../services/local_timetable_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  static final _data = CampusFirestoreService();
  final _timetableService = const LocalTimetableService();

  late String _selectedDay =
      TimetableEntry.weekdays[DateTime.now().weekday - 1];
  List<TimetableEntry> _timetableEntries = [];
  bool _isLoadingTimetable = true;
  String? _timetableError;

  @override
  void initState() {
    super.initState();
    _loadTimetable();
  }

  Future<void> _loadTimetable() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      setState(() {
        _isLoadingTimetable = false;
        _timetableError = 'Sign in to view your timetable.';
      });
      return;
    }

    try {
      final entries = await _timetableService.loadEntries(userId);
      if (!mounted) return;
      setState(() {
        _timetableEntries = entries;
        _isLoadingTimetable = false;
        _timetableError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoadingTimetable = false;
        _timetableError = 'Could not load your timetable: $error';
      });
    }
  }

  Future<void> _editTimetable() async {
    await Navigator.of(context).pushNamed(AppRoutes.editTimetable);
    if (mounted) await _loadTimetable();
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return AppShell(
      selectedTab: 0,
      selectedDrawerSection: 4,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: 12,
            right: 80, // was -80; larger value = further left
            width: 380,
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.20, // was 0.08
                child: Image.asset(
                  Theme.of(context).brightness == Brightness.dark
                      ? 'assets/courses_dark.png'
                      : 'assets/courses.jpg',
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
          if (uid == null)
            _message('Sign in to view your timetable and courses.')
          else
            _page(uid),
        ],
      ),
    );
  }

  Widget _page(String uid) {
    final todaysEntries =
        _timetableEntries.where((entry) => entry.day == _selectedDay).toList()
          ..sort((a, b) => a.startMinute.compareTo(b.startMinute));

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        const SizedBox(height: 16),
        Text(
          'Courses & Timetable',
          style: AppTheme.paragraph.copyWith(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : AppTheme.primary,
          ),
        ),
        const SizedBox(height: 16),
        _daySelector(),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '$_selectedDay Timetable',
              style: AppTheme.paragraph.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            TextButton.icon(
              onPressed: _editTimetable,
              icon: const Icon(Icons.edit_calendar_outlined),
              label: const Text('Edit Timetable'),
            ),
          ],
        ),
        if (_isLoadingTimetable)
          const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_timetableError != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(_timetableError!),
          )
        else if (todaysEntries.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text('No timetable entries for this day.'),
          )
        else
          ...todaysEntries.map(_timetableCard),
        const Divider(height: 28),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Registered Courses',
              style: AppTheme.paragraph.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.of(context).pushNamed(AppRoutes.editCourses),
              child: const Text('Edit Courses'),
            ),
          ],
        ),
        _registeredCourses(uid),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _registeredCourses(String uid) {
    return StreamBuilder<List<String>>(
      stream: _data.watchStudentCourseCodes(uid),
      builder: (context, registrationSnapshot) {
        if (registrationSnapshot.hasError) {
          return Text(
            'Could not load registered courses: ${registrationSnapshot.error}',
          );
        }
        if (!registrationSnapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        return StreamBuilder<List<CampusCourse>>(
          stream: _data.watchCourses(),
          builder: (context, coursesSnapshot) {
            if (coursesSnapshot.hasError) {
              return Text(
                'Could not load course details: ${coursesSnapshot.error}',
              );
            }
            if (!coursesSnapshot.hasData) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              );
            }

            final registrations = registrationSnapshot.data!.toSet();
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final cardColor = isDark
                ? AppTheme.darkCardBackground
                : Colors.white;
            final courses = coursesSnapshot.data!
                .where((course) => registrations.contains(course.code))
                .toList();
            final knownCodes = courses.map((course) => course.code).toSet();
            final missingCodes = registrations.difference(knownCodes);
            if (courses.isEmpty && missingCodes.isEmpty) {
              return const Text('You have not registered for any courses.');
            }
            return Column(
              children: [
                ...courses.map(_courseCard),
                ...missingCodes.map(
                  (code) => Card(
                    color: cardColor,
                    child: ListTile(
                      leading: isDark
                          ? const Icon(Icons.menu_book, color: Colors.white)
                          : null,
                      title: Text(
                        code,
                        style: TextStyle(
                          color: isDark ? Colors.white : null,
                          fontWeight: isDark ? FontWeight.bold : null,
                        ),
                      ),
                      subtitle: Text(
                        'Course details are unavailable.',
                        style: TextStyle(
                          color: isDark ? Colors.white : null,
                          fontWeight: isDark ? FontWeight.bold : null,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _daySelector() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: TimetableEntry.weekdays.map((day) {
          final selected = day == _selectedDay;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(day.substring(0, 3)),
              selected: selected,
              onSelected: (_) => setState(() => _selectedDay = day),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _timetableCard(TimetableEntry entry) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: const Icon(Icons.schedule, color: AppTheme.primary),
        title: Text(
          entry.courseName,
          style: AppTheme.paragraph.copyWith(fontWeight: FontWeight.bold),
        ),
        subtitle: Text('${entry.hours} • ${entry.instructor}'),
      ),
    );
  }

  Widget _courseCard(CampusCourse course) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      color: isDark ? AppTheme.darkCardBackground : Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        title: Text(
          course.name,
          style: AppTheme.paragraph.copyWith(
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : null,
          ),
        ),
        subtitle: Text(
          '${course.code} • ${course.credits} Credits',
          style: AppTheme.paragraph.copyWith(
            fontWeight: isDark ? FontWeight.bold : null,
            color: isDark ? Colors.white : null,
          ),
        ),
        leading: Icon(
          Icons.menu_book,
          color: isDark ? Colors.white : AppTheme.primary,
        ),
      ),
    );
  }

  Widget _message(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(message, textAlign: TextAlign.center),
      ),
    );
  }
}
