import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class TimetableEntry {
  const TimetableEntry({
    required this.id,
    required this.day,
    required this.courseName,
    required this.instructor,
    required this.startMinute,
    required this.endMinute,
  });

  factory TimetableEntry.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final day = json['day'];
    final courseName = json['courseName'];
    final instructor = json['instructor'];
    final startMinute = json['startMinute'];
    final endMinute = json['endMinute'];
    final legacyHours = json['hours'];
    if (id is! String ||
        day is! String ||
        !weekdays.contains(day) ||
        courseName is! String ||
        instructor is! String) {
      throw const FormatException('A saved timetable entry is invalid.');
    }
    final parsedMinutes = startMinute is int && endMinute is int
        ? (startMinute, endMinute)
        : legacyHours is String
        ? _normalizeLegacyHours(_parseLegacyHours(legacyHours))
        : null;
    if (parsedMinutes == null ||
        parsedMinutes.$1 < firstStartMinute ||
        parsedMinutes.$2 > lastEndMinute ||
        parsedMinutes.$1 >= parsedMinutes.$2 ||
        (parsedMinutes.$1 - firstStartMinute) % intervalMinutes != 0 ||
        (parsedMinutes.$2 - firstStartMinute) % intervalMinutes != 0) {
      throw const FormatException('A saved timetable entry has invalid hours.');
    }
    return TimetableEntry(
      id: id,
      day: day,
      courseName: courseName,
      instructor: instructor,
      startMinute: parsedMinutes.$1,
      endMinute: parsedMinutes.$2,
    );
  }

  static const weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const firstStartMinute = 8 * 60 + 30;
  static const lastEndMinute = 16 * 60 + 30;
  static const intervalMinutes = 30;

  final String id;
  final String day;
  final String courseName;
  final String instructor;
  final int startMinute;
  final int endMinute;

  String get hours => '${formatTime(startMinute)} - ${formatTime(endMinute)}';

  Map<String, Object> toJson() => {
    'id': id,
    'day': day,
    'courseName': courseName,
    'instructor': instructor,
    'startMinute': startMinute,
    'endMinute': endMinute,
  };

  static String formatTime(int minuteOfDay) {
    final hour24 = minuteOfDay ~/ 60;
    final minute = minuteOfDay % 60;
    final period = hour24 < 12 ? 'AM' : 'PM';
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    return '$hour12:${minute.toString().padLeft(2, '0')} $period';
  }

  static (int, int)? _parseLegacyHours(String hours) {
    final times = RegExp(
      r'(\d{1,2}):(\d{2})\s*(AM|PM)',
      caseSensitive: false,
    ).allMatches(hours).toList();
    if (times.length != 2) return null;

    int? toMinutes(RegExpMatch match) {
      var hour = int.tryParse(match.group(1)!);
      final minute = int.tryParse(match.group(2)!);
      final period = match.group(3)!.toUpperCase();
      if (hour == null ||
          minute == null ||
          hour < 1 ||
          hour > 12 ||
          minute > 59) {
        return null;
      }
      if (hour == 12) hour = 0;
      if (period == 'PM') hour += 12;
      return hour * 60 + minute;
    }

    final start = toMinutes(times[0]);
    final end = toMinutes(times[1]);
    if (start == null || end == null) return null;
    return (start, end);
  }

  static (int, int)? _normalizeLegacyHours((int, int)? times) {
    if (times == null) return null;
    int snap(int minute) {
      final slot = ((minute - firstStartMinute) / intervalMinutes).round();
      return firstStartMinute + slot * intervalMinutes;
    }

    final start = snap(times.$1)
        .clamp(firstStartMinute, lastEndMinute - intervalMinutes)
        .toInt();
    final end = snap(times.$2)
        .clamp(start + intervalMinutes, lastEndMinute)
        .toInt();
    return (start, end);
  }
}

class NextLecture {
  const NextLecture({
    required this.entry,
    required this.startsAt,
    required this.endsAt,
  });

  final TimetableEntry entry;
  final DateTime startsAt;
  final DateTime endsAt;
}

NextLecture? findNextLecture(List<TimetableEntry> entries, DateTime now) {
  NextLecture? next;
  for (final entry in entries) {
    final weekday = TimetableEntry.weekdays.indexOf(entry.day) + 1;
    final daysUntil = (weekday - now.weekday + 7) % 7;
    var startsAt = DateTime(
      now.year,
      now.month,
      now.day + daysUntil,
      entry.startMinute ~/ 60,
      entry.startMinute % 60,
    );
    var endsAt = DateTime(
      now.year,
      now.month,
      now.day + daysUntil,
      entry.endMinute ~/ 60,
      entry.endMinute % 60,
    );

    if (endsAt.isBefore(now) || endsAt.isAtSameMomentAs(now)) {
      startsAt = startsAt.add(const Duration(days: 7));
      endsAt = endsAt.add(const Duration(days: 7));
    }

    if (next == null || startsAt.isBefore(next.startsAt)) {
      next = NextLecture(entry: entry, startsAt: startsAt, endsAt: endsAt);
    }
  }
  return next;
}

class LocalTimetableService {
  const LocalTimetableService();

  String _storageKey(String userId) => 'timetable_$userId';

  Future<List<TimetableEntry>> loadEntries(String userId) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getString(_storageKey(userId));
    if (saved == null) return [];

    final decoded = jsonDecode(saved);
    if (decoded is! List) {
      throw const FormatException('Saved timetable data is invalid.');
    }
    return decoded.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('A saved timetable entry is invalid.');
      }
      return TimetableEntry.fromJson(item);
    }).toList();
  }

  Future<void> saveEntries(String userId, List<TimetableEntry> entries) async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = jsonEncode(entries.map((entry) => entry.toJson()).toList());
    final saved = await preferences.setString(_storageKey(userId), encoded);
    if (!saved) {
      throw StateError('The timetable could not be saved on this device.');
    }
  }
}
