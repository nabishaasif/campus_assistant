import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/booking_rules.dart';
import 'class_session.dart';

/// An admin booking of one room for one date and time range, for example a
/// society meeting or an extra class.
class RoomBooking {
  const RoomBooking({
    required this.id,
    required this.roomId,
    required this.buildingId,
    required this.dateKey,
    required this.startMinute,
    required this.endMinute,
    required this.purpose,
    required this.createdBy,
    required this.createdByName,
    this.cancelled = false,
    this.createdAt,
  });

  static const maxPurposeLength = 120;
  static const statusActive = 'active';
  static const statusCancelled = 'cancelled';

  final String id;
  final String roomId;
  final String buildingId;

  /// The day, as `2026-12-14` (easy to query and sort).
  final String dateKey;
  final int startMinute;
  final int endMinute;
  final String purpose;

  /// Uid and name of the admin who made the booking.
  final String createdBy;
  final String createdByName;
  final bool cancelled;
  final DateTime? createdAt;

  bool get isActive => !cancelled;
  DateTime get date => parseDateKey(dateKey);
  int get durationMinutes => endMinute - startMinute;

  /// Does this booking overlap the time range on the same room and day?
  bool overlaps(String roomId, String dateKey, int start, int end) =>
      this.roomId == roomId &&
      this.dateKey == dateKey &&
      startMinute < end &&
      start < endMinute;

  /// The booking in the same shape as a lecture, so room status and the
  /// timeline can treat both the same way.
  ClassSession toSession() => ClassSession(
    id: 'booking_$id',
    roomId: roomId,
    courseCode: 'BOOKED',
    courseName: purpose,
    teacher: createdByName,
    section: '',
    day: date.weekday,
    startMinute: startMinute,
    endMinute: endMinute,
    isBooking: true,
    purpose: purpose,
  );

  /// Throws [FormatException] for broken documents so the service can skip
  /// them instead of crashing a list.
  factory RoomBooking.fromMap(String id, Map<String, dynamic> d) {
    final start = d['startMinute'];
    final end = d['endMinute'];
    if (d['roomId'] is! String ||
        d['buildingId'] is! String ||
        d['dateKey'] is! String ||
        !isValidDateKey(d['dateKey'] as String) ||
        start is! int ||
        end is! int ||
        end <= start ||
        d['purpose'] is! String ||
        d['createdBy'] is! String) {
      throw FormatException('Booking $id has invalid fields.');
    }
    final created = d['createdAt'];
    return RoomBooking(
      id: id,
      roomId: d['roomId'] as String,
      buildingId: d['buildingId'] as String,
      dateKey: d['dateKey'] as String,
      startMinute: start,
      endMinute: end,
      purpose: d['purpose'] as String,
      createdBy: d['createdBy'] as String,
      createdByName: d['createdByName'] is String
          ? d['createdByName'] as String
          : 'Admin',
      cancelled: d['status'] == statusCancelled,
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }
}
