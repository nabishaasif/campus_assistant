import '../models/class_session.dart';
import '../models/room_booking.dart';
import 'formatters.dart';
import 'room_status_calculator.dart';

/// `2026-12-14` for a date (the time of day is ignored).
String dateKeyOf(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

final _dateKeyPattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

bool isValidDateKey(String key) {
  if (!_dateKeyPattern.hasMatch(key)) return false;
  final d = DateTime.tryParse(key);
  return d != null && dateKeyOf(d) == key;
}

DateTime parseDateKey(String key) {
  final p = key.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

/// The shortest booking the app allows.
const int kMinBookingMinutes = 15;

/// Why a booking time is not allowed, or null when it is fine.
String? validateBookingTime({
  required DateTime date,
  required int startMinute,
  required int endMinute,
  required DateTime now,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(date.year, date.month, date.day);
  if (day.isBefore(today)) return 'Choose today or a later date.';
  if (!isTeachingDay(day.weekday)) {
    return 'Rooms can be booked Monday to Friday only.';
  }
  if (endMinute <= startMinute) return 'The end time must be after the start.';
  if (endMinute - startMinute < kMinBookingMinutes) {
    return 'A booking must be at least $kMinBookingMinutes minutes.';
  }
  if (startMinute < kCampusOpenMinute || endMinute > kCampusCloseMinute) {
    return 'Bookings must be between ${formatClock(kCampusOpenMinute)} '
        'and ${formatClock(kCampusCloseMinute)}.';
  }
  if (day == today && endMinute <= now.hour * 60 + now.minute) {
    return 'That time has already passed.';
  }
  return null;
}

/// A short description of what already uses the room in that time range, or
/// null if the room is free. Looks at weekly lectures and active bookings.
String? findBookingConflict({
  required String roomId,
  required DateTime date,
  required int startMinute,
  required int endMinute,
  required List<ClassSession> lectures,
  required List<RoomBooking> bookings,
}) {
  for (final s in lectures) {
    if (s.roomId == roomId &&
        !s.isBooking &&
        s.day == date.weekday &&
        s.startMinute < endMinute &&
        startMinute < s.endMinute) {
      return '${s.courseCode} ${s.courseName} '
          '(${formatClock(s.startMinute)} to ${formatClock(s.endMinute)})';
    }
  }
  final key = dateKeyOf(date);
  for (final b in bookings) {
    if (b.isActive && b.overlaps(roomId, key, startMinute, endMinute)) {
      return 'Booked for ${b.purpose} '
          '(${formatClock(b.startMinute)} to ${formatClock(b.endMinute)})';
    }
  }
  return null;
}

/// Orders bookings by date, then start time.
int compareBookings(RoomBooking a, RoomBooking b) {
  final byDate = a.dateKey.compareTo(b.dateKey);
  return byDate != 0 ? byDate : a.startMinute.compareTo(b.startMinute);
}
