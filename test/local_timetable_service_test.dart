import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:campus_assistant/services/local_timetable_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('saves timetable entries locally and scopes them per user', () async {
    const service = LocalTimetableService();
    const entry = TimetableEntry(
      id: 'entry-1',
      day: 'Wednesday',
      courseName: 'Data Structures',
      instructor: 'Dr. Morgan',
      startMinute: 9 * 60,
      endMinute: 10 * 60 + 30,
    );

    await service.saveEntries('student-a', [entry]);

    final savedEntries = await service.loadEntries('student-a');
    expect(savedEntries, hasLength(1));
    expect(savedEntries.single.toJson(), entry.toJson());
    expect(await service.loadEntries('student-b'), isEmpty);
  });

  test('reads old manually-entered hour strings and exposes their times', () {
    final entry = TimetableEntry.fromJson({
      'id': 'legacy',
      'day': 'Wednesday',
      'courseName': 'Data Structures',
      'instructor': 'Dr. Morgan',
      'hours': '09:00 AM - 10:30 AM',
    });

    expect(entry.startMinute, 9 * 60);
    expect(entry.endMinute, 10 * 60 + 30);
    expect(entry.hours, '9:00 AM - 10:30 AM');
  });

  test('normalizes old timetable times to the new half-hour slots', () {
    final entry = TimetableEntry.fromJson({
      'id': 'legacy',
      'day': 'Wednesday',
      'courseName': 'Data Structures',
      'instructor': 'Dr. Morgan',
      'hours': '09:15 AM - 10:20 AM',
    });

    expect(entry.startMinute, 9 * 60 + 30);
    expect(entry.endMinute, 10 * 60 + 30);
  });

  test('finds the next lecture relative to the selected weekly schedule', () {
    final lecture = TimetableEntry(
      id: 'morning-class',
      day: 'Monday',
      courseName: 'Databases',
      instructor: 'Dr. Morgan',
      startMinute: 9 * 60,
      endMinute: 10 * 60,
    );

    final next = findNextLecture(
      [lecture],
      DateTime(2026, 12, 7, 8, 0), // Monday
    );

    expect(next?.entry.courseName, 'Databases');
    expect(next?.startsAt, DateTime(2026, 12, 7, 9, 0));
  });
}
