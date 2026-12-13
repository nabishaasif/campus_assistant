import '../models/class_session.dart';
import '../models/room_status.dart';

/// Campus teaching hours, in minutes after midnight (8:30 AM to 5:00 PM).
const int kCampusOpenMinute = 8 * 60 + 30;
const int kCampusCloseMinute = 17 * 60;

/// Teaching days: Monday (1) to Friday (5).
bool isTeachingDay(int weekday) => weekday >= 1 && weekday <= 5;

/// Works out what a room is doing at [at], given all of that room's weekly
/// sessions. Pure function: no clock, no Firebase, easy to test.
///
/// - Outside teaching hours or on weekends: closed.
/// - A class is running: inClass (busyUntil skips back-to-back classes).
/// - A class starts within [soonMinutes]: startingSoon.
/// - Otherwise: free until the next class, or until closing time.
RoomStatus roomStatusAt(
  List<ClassSession> roomSessions,
  DateTime at, {
  int soonMinutes = 15,
}) {
  final minute = at.hour * 60 + at.minute;
  if (!isTeachingDay(at.weekday) ||
      minute < kCampusOpenMinute ||
      minute >= kCampusCloseMinute) {
    return const RoomStatus(state: RoomState.closed);
  }

  final today = roomSessions.where((s) => s.day == at.weekday).toList()
    ..sort((a, b) => a.startMinute.compareTo(b.startMinute));

  for (final session in today) {
    if (session.isOngoingAt(minute)) {
      var busyUntil = session.endMinute;
      for (final later in today) {
        if (later.startMinute <= busyUntil && later.endMinute > busyUntil) {
          busyUntil = later.endMinute;
        }
      }
      final upcoming = today.where((s) => s.startMinute >= busyUntil);
      return RoomStatus(
        state: RoomState.inClass,
        current: session,
        next: upcoming.isEmpty ? null : upcoming.first,
        busyUntilMinute: busyUntil,
      );
    }
  }

  final upcoming = today.where((s) => s.startMinute > minute);
  final next = upcoming.isEmpty ? null : upcoming.first;
  final freeUntil = next?.startMinute ?? kCampusCloseMinute;
  final soon = next != null && next.startMinute - minute <= soonMinutes;
  return RoomStatus(
    state: soon ? RoomState.startingSoon : RoomState.free,
    next: next,
    freeUntilMinute: freeUntil,
  );
}

/// How many rooms are in each state.
Map<RoomState, int> countStates(Iterable<RoomStatus> statuses) {
  final counts = {for (final s in RoomState.values) s: 0};
  for (final status in statuses) {
    counts[status.state] = counts[status.state]! + 1;
  }
  return counts;
}
