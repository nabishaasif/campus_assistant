import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../data/sample_schedule.dart';
import '../models/campus_schedule.dart';
import '../models/class_session.dart';
import '../models/room.dart';
import '../models/room_booking.dart';
import '../utils/booking_rules.dart';
import 'booking_service.dart';

/// Gives screens the live room list and weekly class schedule.
///
/// It reads the `rooms` and `class_sessions` collections. If those are empty,
/// not readable yet (security rules not deployed), or Firebase is not
/// available, it serves the built-in sample schedule instead, so the app
/// always has something realistic to show.
class RoomService {
  /// [source] replaces the data stream; used by tests.
  RoomService({Stream<CampusSchedule>? source, DateTime Function()? clock})
    : _source = source,
      _clock = clock ?? DateTime.now;

  final Stream<CampusSchedule>? _source;
  final DateTime Function() _clock;

  Stream<CampusSchedule> watch() => _source ?? _liveOrSample();

  Stream<CampusSchedule> _liveOrSample() {
    late final StreamController<CampusSchedule> controller;
    final subscriptions = <StreamSubscription<dynamic>>[];

    controller = StreamController<CampusSchedule>(
      onListen: () {
        FirebaseFirestore firestore;
        try {
          firestore = FirebaseFirestore.instance;
        } catch (error) {
          debugPrint(
            'RoomService: Firebase unavailable, using sample ($error)',
          );
          controller.add(sampleSchedule);
          return;
        }

        List<Room>? rooms;
        List<ClassSession>? sessions;
        // Bookings are optional: if they cannot be read (rules not deployed
        // yet) the app still shows the weekly schedule.
        var bookings = <RoomBooking>[];

        void emit() {
          if (rooms == null || sessions == null) return;
          final base = rooms!.isEmpty
              ? sampleSchedule
              : CampusSchedule(rooms: rooms!, sessions: sessions!);
          controller.add(base.withBookings(bookings));
        }

        void fallBack(Object error) {
          debugPrint('RoomService: using sample schedule ($error)');
          controller.add(sampleSchedule);
        }

        subscriptions.add(
          firestore.collection('rooms').snapshots().listen((snapshot) {
            rooms = _parse(snapshot.docs, Room.fromMap);
            emit();
          }, onError: fallBack),
        );
        subscriptions.add(
          firestore.collection('class_sessions').snapshots().listen((snapshot) {
            sessions = _parse(snapshot.docs, ClassSession.fromMap);
            emit();
          }, onError: fallBack),
        );
        subscriptions.add(
          FirestoreBookingStore()
              .watchFrom(dateKeyOf(_clock()))
              .listen(
                (list) {
                  bookings = list;
                  emit();
                },
                onError: (Object error) {
                  debugPrint('RoomService: bookings unavailable ($error)');
                },
              ),
        );
      },
      onCancel: () async {
        for (final subscription in subscriptions) {
          await subscription.cancel();
        }
      },
    );
    return controller.stream;
  }

  /// Parses documents, skipping (and logging) any that are malformed.
  static List<T> _parse<T>(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
    T Function(String id, Map<String, dynamic> data) parse,
  ) {
    final result = <T>[];
    for (final doc in docs) {
      try {
        result.add(parse(doc.id, doc.data()));
      } on FormatException catch (error) {
        debugPrint('RoomService: skipped ${doc.id}: ${error.message}');
      }
    }
    return result;
  }
}
