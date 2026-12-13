import 'package:campus_assistant/data/campus_map_data.dart';
import 'package:campus_assistant/data/sample_schedule.dart';
import 'package:campus_assistant/models/class_session.dart';
import 'package:campus_assistant/models/room_status.dart';
import 'package:campus_assistant/utils/formatters.dart';
import 'package:campus_assistant/utils/room_status_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

ClassSession _s(int day, int start, int end, [String code = 'CSC303']) =>
    ClassSession(
      id: '$code$day$start',
      roomId: 'r',
      courseCode: code,
      courseName: 'Course',
      teacher: 'Dr. X',
      section: 'BCS-5A',
      day: day,
      startMinute: start,
      endMinute: end,
    );

// 2026-12-14 is a Monday.
DateTime _mon(int h, int m) => DateTime(2026, 12, 14, h, m);

void main() {
  final sessions = [
    _s(1, 600, 690),
    _s(1, 690, 780, 'MTH231'),
    _s(1, 840, 930),
  ];

  test(
    'class running now: in class, busy until end of back-to-back classes',
    () {
      final status = roomStatusAt(sessions, _mon(10, 30));
      expect(status.state, RoomState.inClass);
      expect(status.current!.courseCode, 'CSC303');
      expect(status.busyUntilMinute, 780);
      expect(status.next!.startMinute, 840);
    },
  );

  test('free until the next class starts', () {
    final status = roomStatusAt(sessions, _mon(13, 10));
    expect(status.state, RoomState.free);
    expect(status.freeUntilMinute, 840);
  });

  test('starting soon within 15 minutes', () {
    expect(roomStatusAt(sessions, _mon(13, 45)).state, RoomState.startingSoon);
    expect(roomStatusAt(sessions, _mon(13, 44)).state, RoomState.free);
  });

  test('free until closing time when nothing is left today', () {
    final status = roomStatusAt(sessions, _mon(15, 45));
    expect(status.state, RoomState.free);
    expect(status.freeUntilMinute, kCampusCloseMinute);
    expect(status.next, isNull);
  });

  test('closed before opening, after closing and on weekends', () {
    expect(roomStatusAt(sessions, _mon(8, 0)).state, RoomState.closed);
    expect(roomStatusAt(sessions, _mon(17, 0)).state, RoomState.closed);
    expect(
      roomStatusAt(sessions, DateTime(2026, 12, 13, 10, 0)).state,
      RoomState.closed,
    );
  });

  test('a class that ends exactly now has finished', () {
    expect(roomStatusAt(sessions, _mon(11, 30)).current!.courseCode, 'MTH231');
    expect(roomStatusAt([_s(1, 600, 690)], _mon(11, 30)).state, RoomState.free);
  });

  test('sessions on other days are ignored', () {
    expect(roomStatusAt([_s(2, 600, 690)], _mon(10, 30)).state, RoomState.free);
  });

  test('countStates counts each state', () {
    final counts = countStates([
      roomStatusAt(sessions, _mon(10, 30)),
      roomStatusAt(sessions, _mon(13, 10)),
      roomStatusAt(sessions, _mon(13, 10)),
    ]);
    expect(counts[RoomState.inClass], 1);
    expect(counts[RoomState.free], 2);
  });

  group('sample schedule', () {
    test('has a room for every room on the map', () {
      final expected = [
        for (final s in kShapes)
          for (final g in s.groups) ...g.rooms,
      ];
      expect(sampleSchedule.rooms.length, expected.length);
      expect(
        sampleSchedule.rooms.map((r) => r.id).toSet().length,
        expected.length,
      );
    });

    test('never double-books a room and stays inside teaching hours', () {
      for (final room in sampleSchedule.rooms) {
        final list = sampleSchedule.sessionsFor(room.id);
        for (var i = 0; i < list.length; i++) {
          expect(list[i].startMinute, greaterThanOrEqualTo(kCampusOpenMinute));
          expect(list[i].endMinute, lessThanOrEqualTo(kCampusCloseMinute));
          expect(isTeachingDay(list[i].day), isTrue);
          if (i > 0 && list[i - 1].day == list[i].day) {
            expect(
              list[i].startMinute,
              greaterThanOrEqualTo(list[i - 1].endMinute),
            );
          }
        }
      }
    });

    test('mid-morning on a weekday has both busy and free rooms', () {
      final at = _mon(10, 30);
      final counts = countStates(
        sampleSchedule.rooms.map((r) => sampleSchedule.statusOf(r, at)),
      );
      expect(counts[RoomState.inClass], greaterThan(0));
      expect(counts[RoomState.free], greaterThan(0));
    });
  });

  test('time formatters', () {
    expect(formatClock(0), '12:00 AM');
    expect(formatClock(810), '1:30 PM');
    expect(formatClock(630), '10:30 AM');
    expect(formatMinutes(45), '45 min');
    expect(formatMinutes(130), '2h 10m');
    expect(formatMinutes(120), '2h');
    expect(weekdayShort(1), 'Mon');
  });
}
