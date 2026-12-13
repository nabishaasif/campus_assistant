import 'package:flutter/material.dart';

import '../../models/room.dart';
import '../../models/room_status.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';

/// How each room state looks and reads. Colours come from the theme tones,
/// so the same meaning is the same colour on every screen.
extension RoomStateStyle on RoomState {
  String get label => switch (this) {
    RoomState.free => 'Free',
    RoomState.startingSoon => 'Starting soon',
    RoomState.inClass => 'In class',
    RoomState.closed => 'Closed',
  };

  /// Short enough for a small room tile.
  String get shortLabel => switch (this) {
    RoomState.startingSoon => 'Soon',
    _ => label,
  };

  StatusTone get tone => switch (this) {
    RoomState.free => StatusTone.success,
    RoomState.startingSoon => StatusTone.warning,
    RoomState.inClass => StatusTone.danger,
    RoomState.closed => StatusTone.neutral,
  };
}

/// Wording that knows whether the room is busy with a lecture or an admin
/// booking, so students see "Booked" when someone reserved the room.
extension RoomStatusText on RoomStatus {
  bool get isBooked => state == RoomState.inClass && current?.isBooking == true;

  String get label => isBooked ? 'Booked' : state.label;
  String get shortLabel => isBooked ? 'Booked' : state.shortLabel;
}

/// One line that sums up a room, for tiles and lists.
String roomStatusLine(RoomStatus status) {
  switch (status.state) {
    case RoomState.free:
      return 'Free until ${formatClock(status.freeUntilMinute!)}';
    case RoomState.startingSoon:
      final next = status.next!;
      return next.isBooking
          ? 'Booked from ${formatClock(next.startMinute)}'
          : '${next.courseCode} at ${formatClock(next.startMinute)}';
    case RoomState.inClass:
      final until = formatClock(status.busyUntilMinute!);
      return status.isBooked
          ? 'Booked until $until'
          : '${status.current!.courseCode} till $until';
    case RoomState.closed:
      return 'Campus closed';
  }
}

IconData facilityIcon(String facility) => switch (facility) {
  Room.projector => Icons.videocam_outlined,
  Room.ac => Icons.ac_unit,
  Room.computers => Icons.computer_outlined,
  Room.whiteboard => Icons.draw_outlined,
  _ => Icons.check_circle_outline,
};

String facilityLabel(String facility) => switch (facility) {
  Room.projector => 'Projector',
  Room.ac => 'Air conditioning',
  Room.computers => 'Computers',
  Room.whiteboard => 'Whiteboard',
  _ => facility,
};
