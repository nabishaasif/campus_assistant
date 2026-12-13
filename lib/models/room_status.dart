import 'class_session.dart';

/// What a room is doing at a moment in time.
enum RoomState { free, startingSoon, inClass, closed }

/// The state of one room at one moment, with the details a screen needs.
class RoomStatus {
  const RoomStatus({
    required this.state,
    this.current,
    this.next,
    this.freeUntilMinute,
    this.busyUntilMinute,
  });

  final RoomState state;

  /// The class happening now (only when [state] is inClass).
  final ClassSession? current;

  /// The next class later today, if any.
  final ClassSession? next;

  /// For free and startingSoon: the minute the room is taken again, or the
  /// minute the campus closes when nothing else is scheduled.
  final int? freeUntilMinute;

  /// For inClass: the minute the room becomes free (after back-to-back
  /// classes, the end of the last one).
  final int? busyUntilMinute;

  bool get isAvailable =>
      state == RoomState.free || state == RoomState.startingSoon;
}
