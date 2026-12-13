import 'class_session.dart';
import 'room.dart';
import 'room_booking.dart';
import '../utils/booking_rules.dart';
import 'room_status.dart';
import '../utils/room_status_calculator.dart';

/// All rooms and weekly class sessions on campus, with lookups.
class CampusSchedule {
  CampusSchedule({
    required this.rooms,
    required this.sessions,
    this.bookings = const [],
  });

  final List<Room> rooms;
  final List<ClassSession> sessions;

  /// Admin bookings (active and cancelled) from today onwards.
  final List<RoomBooking> bookings;

  /// The same schedule with different bookings.
  CampusSchedule withBookings(List<RoomBooking> bookings) =>
      CampusSchedule(rooms: rooms, sessions: sessions, bookings: bookings);

  late final Map<String, Room> _roomsById = {for (final r in rooms) r.id: r};
  late final Map<String, List<ClassSession>> _sessionsByRoom = () {
    final map = <String, List<ClassSession>>{};
    for (final s in sessions) {
      map.putIfAbsent(s.roomId, () => []).add(s);
    }
    for (final list in map.values) {
      list.sort((a, b) {
        final byDay = a.day.compareTo(b.day);
        return byDay != 0 ? byDay : a.startMinute.compareTo(b.startMinute);
      });
    }
    return map;
  }();

  Room? roomById(String id) => _roomsById[id];

  List<Room> roomsIn(String buildingId) =>
      rooms.where((r) => r.buildingId == buildingId).toList();

  /// Sessions for a room, sorted by day then start time.
  List<ClassSession> sessionsFor(String roomId) =>
      _sessionsByRoom[roomId] ?? const [];

  /// Weekly lectures of the room plus the active bookings on [date].
  List<ClassSession> sessionsOn(String roomId, DateTime date) {
    final key = dateKeyOf(date);
    return [
      ...sessionsFor(roomId),
      for (final b in bookings)
        if (b.isActive && b.roomId == roomId && b.dateKey == key) b.toSession(),
    ];
  }

  /// Active bookings of a room from [from] onwards, soonest first.
  List<RoomBooking> upcomingBookings(String roomId, DateTime from) {
    final key = dateKeyOf(from);
    final list = [
      for (final b in bookings)
        if (b.isActive && b.roomId == roomId && b.dateKey.compareTo(key) >= 0)
          b,
    ]..sort(compareBookings);
    return list;
  }

  RoomStatus statusOf(Room room, DateTime at) =>
      roomStatusAt(sessionsOn(room.id, at), at);
}
