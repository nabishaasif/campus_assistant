import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/campus_schedule.dart';
import '../models/room.dart';
import '../models/room_booking.dart';
import '../models/student_profile.dart';
import '../utils/booking_rules.dart';

/// Thrown when someone who is not an admin tries to book or cancel.
class BookingPermissionException implements Exception {
  const BookingPermissionException();

  @override
  String toString() => 'Only an administrator can book or cancel rooms.';
}

/// Thrown when a booking cannot be saved (bad time, purpose, or a clash).
class BookingException implements Exception {
  const BookingException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Where bookings are stored. The real one is Firestore; tests use memory.
abstract class BookingStore {
  /// Active and cancelled bookings from [fromDateKey] onwards.
  Stream<List<RoomBooking>> watchFrom(String fromDateKey);

  /// Bookings on one day (to check for clashes just before saving).
  Future<List<RoomBooking>> forDate(String dateKey);

  Future<String> add(Map<String, Object?> data);

  Future<void> cancel(String id, String adminUid);

  /// The role saved for [uid] in the users collection, or null.
  Future<String?> roleOf(String uid);
}

class FirestoreBookingStore implements BookingStore {
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _bookings =>
      _db.collection('room_bookings');

  List<RoomBooking> _parse(QuerySnapshot<Map<String, dynamic>> s) {
    final list = <RoomBooking>[];
    for (final doc in s.docs) {
      try {
        list.add(RoomBooking.fromMap(doc.id, doc.data()));
      } on FormatException catch (e) {
        debugPrint('BookingService: skipped ${doc.id}: ${e.message}');
      }
    }
    list.sort(compareBookings);
    return list;
  }

  @override
  Stream<List<RoomBooking>> watchFrom(String fromDateKey) => _bookings
      .where('dateKey', isGreaterThanOrEqualTo: fromDateKey)
      .snapshots()
      .map(_parse);

  @override
  Future<List<RoomBooking>> forDate(String dateKey) async =>
      _parse(await _bookings.where('dateKey', isEqualTo: dateKey).get());

  @override
  Future<String> add(Map<String, Object?> data) async => (await _bookings.add({
    ...data,
    'createdAt': FieldValue.serverTimestamp(),
  })).id;

  @override
  Future<void> cancel(String id, String adminUid) => _bookings.doc(id).update({
    'status': RoomBooking.statusCancelled,
    'cancelledBy': adminUid,
    'cancelledAt': FieldValue.serverTimestamp(),
  });

  @override
  Future<String?> roleOf(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    final role = doc.data()?['role'];
    return role is String ? role : null;
  }
}

/// Room bookings. **Only admins can book or cancel.**
///
/// The role is checked here in the service (first from the profile the app
/// holds, then again from the saved `users/{uid}` document) and checked a
/// third time by the Firestore security rules on the server.
class BookingService {
  BookingService({BookingStore? store, DateTime Function()? clock})
    : _store = store ?? FirestoreBookingStore(),
      _clock = clock ?? DateTime.now;

  final BookingStore _store;
  final DateTime Function() _clock;

  Stream<List<RoomBooking>> watchUpcoming() =>
      _store.watchFrom(dateKeyOf(_clock()));

  Future<void> _requireAdmin(StudentProfile? actor) async {
    if (actor == null || actor.role != 'admin') {
      throw const BookingPermissionException();
    }
    // Do not trust the copy held in the app: check the saved role too.
    final saved = await _store.roleOf(actor.uid);
    if (saved != 'admin') throw const BookingPermissionException();
  }

  /// Books [room] on [date] from [startMinute] to [endMinute].
  /// Returns the new booking id. Throws [BookingPermissionException] for
  /// non-admins and [BookingException] for bad input or a clash.
  Future<String> book({
    required StudentProfile? actor,
    required Room room,
    required DateTime date,
    required int startMinute,
    required int endMinute,
    required String purpose,
    required CampusSchedule schedule,
  }) async {
    await _requireAdmin(actor);
    final admin = actor!;

    final text = purpose.trim();
    if (text.isEmpty) throw const BookingException('Enter the purpose.');
    if (text.length > RoomBooking.maxPurposeLength) {
      throw const BookingException(
        'The purpose can have at most ${RoomBooking.maxPurposeLength} characters.',
      );
    }
    final timeError = validateBookingTime(
      date: date,
      startMinute: startMinute,
      endMinute: endMinute,
      now: _clock(),
    );
    if (timeError != null) throw BookingException(timeError);

    final clash = findBookingConflict(
      roomId: room.id,
      date: date,
      startMinute: startMinute,
      endMinute: endMinute,
      lectures: schedule.sessions,
      bookings: await _store.forDate(dateKeyOf(date)),
    );
    if (clash != null) throw BookingException('Already in use: $clash');

    return _store.add({
      'roomId': room.id,
      'buildingId': room.buildingId,
      'dateKey': dateKeyOf(date),
      'startMinute': startMinute,
      'endMinute': endMinute,
      'purpose': text,
      'createdBy': admin.uid,
      'createdByName': admin.name,
      'status': RoomBooking.statusActive,
    });
  }

  /// Cancels a booking (it stays in the history as cancelled).
  Future<void> cancel({
    required StudentProfile? actor,
    required RoomBooking booking,
  }) async {
    await _requireAdmin(actor);
    if (booking.cancelled) return;
    await _store.cancel(booking.id, actor!.uid);
  }
}
