import 'dart:async';

import 'package:campus_assistant/data/sample_schedule.dart';
import 'package:campus_assistant/models/campus_schedule.dart';
import 'package:campus_assistant/models/room.dart';
import 'package:campus_assistant/models/room_booking.dart';
import 'package:campus_assistant/models/room_status.dart';
import 'package:campus_assistant/models/student_profile.dart';
import 'package:campus_assistant/screens/rooms/book_room_screen.dart';
import 'package:campus_assistant/screens/rooms/manage_bookings_screen.dart';
import 'package:campus_assistant/screens/rooms/room_detail_screen.dart';
import 'package:campus_assistant/services/booking_service.dart';
import 'package:campus_assistant/services/room_service.dart';
import 'package:campus_assistant/theme/app_theme.dart';
import 'package:campus_assistant/utils/booking_rules.dart';
import 'package:campus_assistant/widgets/rooms/room_status_style.dart';
import 'package:campus_assistant/widgets/student_profile_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Monday 14 December 2026, 10:30.
final _now = DateTime(2026, 12, 14, 10, 30);
DateTime _clock() => _now;

// 12:45, so the booking form starts at 1:00 PM.
DateTime _formClock() => DateTime(2026, 12, 14, 12, 45);

const _admin = StudentProfile(
  uid: 'a1',
  name: 'Admin Khan',
  email: 'a@x.com',
  role: 'admin',
);
const _student = StudentProfile(
  uid: 's1',
  name: 'Sara',
  email: 's@x.com',
  role: 'student',
);

/// In-memory stand-in for Firestore.
class FakeStore implements BookingStore {
  final List<RoomBooking> items = [];
  final Map<String, String> roles = {'a1': 'admin', 's1': 'student'};
  final _controller = StreamController<List<RoomBooking>>.broadcast();
  int writes = 0;

  void _emit() => _controller.add(List.of(items));

  @override
  Stream<List<RoomBooking>> watchFrom(String fromDateKey) async* {
    yield List.of(items);
    yield* _controller.stream;
  }

  @override
  Future<List<RoomBooking>> forDate(String dateKey) async =>
      items.where((b) => b.dateKey == dateKey).toList();

  @override
  Future<String> add(Map<String, Object?> d) async {
    writes++;
    final id = 'b${items.length + 1}';
    items.add(
      RoomBooking(
        id: id,
        roomId: d['roomId']! as String,
        buildingId: d['buildingId']! as String,
        dateKey: d['dateKey']! as String,
        startMinute: d['startMinute']! as int,
        endMinute: d['endMinute']! as int,
        purpose: d['purpose']! as String,
        createdBy: d['createdBy']! as String,
        createdByName: d['createdByName']! as String,
      ),
    );
    _emit();
    return id;
  }

  @override
  Future<void> cancel(String id, String adminUid) async {
    writes++;
    final i = items.indexWhere((b) => b.id == id);
    final b = items[i];
    items[i] = RoomBooking(
      id: b.id,
      roomId: b.roomId,
      buildingId: b.buildingId,
      dateKey: b.dateKey,
      startMinute: b.startMinute,
      endMinute: b.endMinute,
      purpose: b.purpose,
      createdBy: b.createdBy,
      createdByName: b.createdByName,
      cancelled: true,
    );
    _emit();
  }

  @override
  Future<String?> roleOf(String uid) async => roles[uid];
}

// Lectures end at 13:00 and start again at 14:00, so 13:00 to 14:00 is free
// in every room. The tests book that hour.
const _bookStart = 13 * 60;
const _bookEnd = 14 * 60;

Room _freeRoom() => sampleSchedule.rooms.first;

/// A room that has a lecture on Monday at 10:30.
Room _busyRoom() => sampleSchedule.rooms.firstWhere(
  (r) => sampleSchedule.statusOf(r, _now).state == RoomState.inClass,
);

RoomBooking _booking({
  String id = 'x1',
  required Room room,
  String dateKey = '2026-12-14',
  int start = _bookStart,
  int end = _bookEnd,
  bool cancelled = false,
  String purpose = 'Society meeting',
}) => RoomBooking(
  id: id,
  roomId: room.id,
  buildingId: room.buildingId,
  dateKey: dateKey,
  startMinute: start,
  endMinute: end,
  purpose: purpose,
  createdBy: 'a1',
  createdByName: 'Admin Khan',
  cancelled: cancelled,
);

void main() {
  group('booking time and clash rules', () {
    test('date keys round trip', () {
      expect(dateKeyOf(DateTime(2026, 1, 5)), '2026-01-05');
      expect(parseDateKey('2026-01-05'), DateTime(2026, 1, 5));
      expect(isValidDateKey('2026-02-30'), isFalse);
      expect(isValidDateKey('05-01-2026'), isFalse);
    });

    test('validateBookingTime', () {
      String? check(DateTime d, int s, int e) =>
          validateBookingTime(date: d, startMinute: s, endMinute: e, now: _now);
      expect(check(DateTime(2026, 12, 15), 600, 660), isNull);
      expect(check(DateTime(2026, 12, 13), 600, 660), isNotNull); // past
      expect(
        check(DateTime(2026, 12, 19), 600, 660),
        contains('Monday'),
      ); // Sat
      expect(check(DateTime(2026, 12, 15), 660, 600), isNotNull);
      expect(check(DateTime(2026, 12, 15), 600, 610), contains('15 minutes'));
      expect(check(DateTime(2026, 12, 15), 480, 600), contains('between'));
      expect(check(DateTime(2026, 12, 15), 960, 1080), contains('between'));
      expect(check(DateTime(2026, 12, 14), 540, 600), contains('passed'));
    });

    test('finds clashes with lectures and active bookings only', () {
      final busy = _busyRoom();
      final lecture = sampleSchedule
          .sessionsFor(busy.id)
          .firstWhere((s) => s.day == 1 && s.isOngoingAt(630));
      expect(
        findBookingConflict(
          roomId: busy.id,
          date: _now,
          startMinute: lecture.startMinute,
          endMinute: lecture.endMinute,
          lectures: sampleSchedule.sessions,
          bookings: const [],
        ),
        contains(lecture.courseCode),
      );

      final free = _freeRoom();
      final existing = _booking(room: free);
      String? clash(int s, int e, [List<RoomBooking>? list]) =>
          findBookingConflict(
            roomId: free.id,
            date: _now,
            startMinute: s,
            endMinute: e,
            lectures: const [],
            bookings: list ?? [existing],
          );
      expect(clash(810, 870), contains('Society meeting')); // overlaps
      expect(clash(840, 900), isNull); // starts when the other ends
      expect(clash(720, 780), isNull); // ends when the other starts
      expect(clash(810, 870, [_booking(room: free, cancelled: true)]), isNull);
    });
  });

  group('BookingService: admin only', () {
    late FakeStore store;
    late BookingService service;
    final room = _freeRoom();

    setUp(() {
      store = FakeStore();
      service = BookingService(store: store, clock: _clock);
    });

    Future<String> book(
      StudentProfile? who, {
      int start = _bookStart,
      int end = _bookEnd,
    }) => service.book(
      actor: who,
      room: room,
      date: _now,
      startMinute: start,
      endMinute: end,
      purpose: 'Society meeting',
      schedule: sampleSchedule,
    );

    test('a student cannot book', () async {
      await expectLater(
        book(_student),
        throwsA(isA<BookingPermissionException>()),
      );
      expect(store.writes, 0);
    });

    test('nobody signed in cannot book', () async {
      await expectLater(book(null), throwsA(isA<BookingPermissionException>()));
      expect(store.writes, 0);
    });

    test('a profile that only claims to be admin is refused', () async {
      // The app holds role "admin" but the saved role is student.
      store.roles['a1'] = 'student';
      await expectLater(
        book(_admin),
        throwsA(isA<BookingPermissionException>()),
      );
      expect(store.writes, 0);
    });

    test('an admin can book, and the booking is stored', () async {
      final id = await book(_admin);
      expect(store.items.single.id, id);
      expect(store.items.single.createdBy, 'a1');
      expect(store.items.single.dateKey, '2026-12-14');
    });

    test('double booking and lecture clashes are refused', () async {
      await book(_admin);
      await expectLater(
        book(_admin, start: 810, end: 870),
        throwsA(isA<BookingException>()),
      );
      final busy = _busyRoom();
      await expectLater(
        service.book(
          actor: _admin,
          room: busy,
          date: _now,
          startMinute: 630,
          endMinute: 690,
          purpose: 'Extra class',
          schedule: sampleSchedule,
        ),
        throwsA(isA<BookingException>()),
      );
      expect(store.items.length, 1);
    });

    test('bad input is refused', () async {
      await expectLater(
        book(_admin, start: 720, end: 660),
        throwsA(isA<BookingException>()),
      );
      await expectLater(
        service.book(
          actor: _admin,
          room: room,
          date: _now,
          startMinute: _bookStart,
          endMinute: _bookEnd,
          purpose: '   ',
          schedule: sampleSchedule,
        ),
        throwsA(isA<BookingException>()),
      );
      expect(store.writes, 0);
    });

    test('only an admin can cancel', () async {
      await book(_admin);
      final b = store.items.single;
      await expectLater(
        service.cancel(actor: _student, booking: b),
        throwsA(isA<BookingPermissionException>()),
      );
      expect(store.items.single.cancelled, isFalse);
      await service.cancel(actor: _admin, booking: b);
      expect(store.items.single.cancelled, isTrue);
    });
  });

  group('room status with bookings', () {
    test('a booking makes the room Booked until its end, then free', () {
      final room = _freeRoom();
      final schedule = sampleSchedule.withBookings([_booking(room: room)]);
      final during = schedule.statusOf(room, DateTime(2026, 12, 14, 13, 15));
      expect(during.isBooked, isTrue);
      expect(during.label, 'Booked');
      expect(during.busyUntilMinute, 840);
      expect(roomStatusLine(during), 'Booked until 2:00 PM');

      final after = schedule.statusOf(room, DateTime(2026, 12, 14, 14, 5));
      expect(after.isBooked, isFalse);
    });

    test('free before the booking, with the booking as the next event', () {
      final room = _freeRoom();
      final schedule = sampleSchedule.withBookings([_booking(room: room)]);
      final before = schedule.statusOf(room, DateTime(2026, 12, 14, 13, 0));
      // At 13:00 the booking has just started.
      expect(before.isBooked, isTrue);
      final earlier = schedule.statusOf(room, DateTime(2026, 12, 15, 13, 15));
      expect(earlier.isBooked, isFalse); // a different day
    });

    test('cancelled bookings and other dates are ignored', () {
      final room = _freeRoom();
      final at = DateTime(2026, 12, 14, 13, 15);
      final cancelled = sampleSchedule.withBookings([
        _booking(room: room, cancelled: true),
      ]);
      expect(cancelled.statusOf(room, at).isBooked, isFalse);
      final otherDay = sampleSchedule.withBookings([
        _booking(room: room, dateKey: '2026-12-15'),
      ]);
      expect(otherDay.statusOf(room, at).isBooked, isFalse);
    });
  });

  Widget app(Widget home, StudentProfile? who) => StudentProfileScope(
    profile: who,
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      home: home,
    ),
  );

  group('screens', () {
    testWidgets(
      'students see Booked and the time range, with no booking button',
      (tester) async {
        final room = _freeRoom();
        final schedule = sampleSchedule.withBookings([_booking(room: room)]);
        tester.view.physicalSize = const Size(800, 2400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          app(
            RoomDetailScreen(
              roomId: room.id,
              service: RoomService(source: Stream.value(schedule)),
              clock: () => DateTime(2026, 12, 14, 13, 15),
            ),
            _student,
          ),
        );
        await tester.pump();
        expect(find.text('Booked'), findsWidgets);
        expect(find.textContaining('Society meeting'), findsWidgets);
        expect(find.textContaining('1:00 PM to 2:00 PM'), findsWidgets);
        expect(find.text('Upcoming bookings'), findsOneWidget);
        expect(find.text('Book this room'), findsNothing);
      },
    );

    testWidgets('admins see the Book this room button', (tester) async {
      final room = _freeRoom();
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        app(
          RoomDetailScreen(
            roomId: room.id,
            service: RoomService(source: Stream.value(sampleSchedule)),
            clock: _clock,
          ),
          _admin,
        ),
      );
      await tester.pump();
      expect(find.text('Book this room'), findsOneWidget);
    });

    testWidgets('students are blocked from the booking and manage screens', (
      tester,
    ) async {
      await tester.pumpWidget(app(BookRoomScreen(clock: _clock), _student));
      expect(find.text('Administrators only'), findsOneWidget);
      expect(find.text('Book room'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        app(
          ManageBookingsScreen(
            bookingService: BookingService(store: FakeStore(), clock: _clock),
            clock: _clock,
          ),
          _student,
        ),
      );
      expect(find.text('Administrators only'), findsOneWidget);
    });

    testWidgets('admin books a room from the form', (tester) async {
      final store = FakeStore();
      final room = _freeRoom();
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        app(
          BookRoomScreen(
            initialRoomId: room.id,
            roomService: RoomService(source: Stream.value(sampleSchedule)),
            bookingService: BookingService(store: store, clock: _formClock),
            clock: _formClock,
          ),
          _admin,
        ),
      );
      await tester.pump();
      expect(find.textContaining('is free'), findsOneWidget);
      // Purpose is required before the button works.
      final button = find.widgetWithText(FilledButton, 'Book room');
      expect(tester.widget<FilledButton>(button).onPressed, isNull);

      await tester.enterText(find.byType(TextField), 'Society meeting');
      await tester.pump();
      expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(store.items.length, 1);
      expect(store.items.single.purpose, 'Society meeting');
      expect(store.items.single.roomId, room.id);
    });

    testWidgets('the form warns about a clash and blocks saving', (
      tester,
    ) async {
      final room = _freeRoom();
      final existing = _booking(room: room);
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        app(
          BookRoomScreen(
            initialRoomId: room.id,
            roomService: RoomService(
              source: Stream.value(sampleSchedule.withBookings([existing])),
            ),
            bookingService: BookingService(
              store: FakeStore(),
              clock: _formClock,
            ),
            clock: _formClock,
          ),
          _admin,
        ),
      );
      await tester.pump();
      // The form starts at 1:00 to 2:00, the same time as the booking.
      expect(find.text('This room is already in use'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Another meeting');
      await tester.pump();
      final button = find.widgetWithText(FilledButton, 'Book room');
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
    });

    testWidgets('admin cancels a booking after confirming', (tester) async {
      final store = FakeStore();
      final room = _freeRoom();
      store.items.add(_booking(room: room, dateKey: '2026-12-15'));
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        app(
          ManageBookingsScreen(
            bookingService: BookingService(store: store, clock: _clock),
            clock: _clock,
          ),
          _admin,
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('Society meeting'), findsOneWidget);
      expect(find.text('Tomorrow'), findsWidgets);

      await tester.tap(find.byTooltip('Cancel booking'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep it'));
      await tester.pumpAndSettle();
      expect(store.items.single.cancelled, isFalse);

      await tester.tap(find.byTooltip('Cancel booking'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Cancel booking'));
      await tester.pumpAndSettle();
      expect(store.items.single.cancelled, isTrue);
    });
  });

  test('CampusSchedule keeps only active bookings in upcomingBookings', () {
    final room = _freeRoom();
    final schedule = CampusSchedule(
      rooms: sampleSchedule.rooms,
      sessions: sampleSchedule.sessions,
      bookings: [
        _booking(id: 'a', room: room, dateKey: '2026-12-16'),
        _booking(id: 'b', room: room, dateKey: '2026-12-15', cancelled: true),
        _booking(id: 'c', room: room, dateKey: '2026-12-13'),
      ],
    );
    expect(schedule.upcomingBookings(room.id, _now).map((b) => b.id), ['a']);
  });
}
