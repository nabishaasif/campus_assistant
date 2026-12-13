import 'package:campus_assistant/data/campus_map_data.dart';
import 'package:campus_assistant/models/map_pin.dart';
import 'package:campus_assistant/screens/map_screen.dart';
import 'package:campus_assistant/services/pin_service.dart';
import 'package:campus_assistant/theme/app_theme.dart';
import 'package:campus_assistant/utils/map_search.dart';
import 'package:campus_assistant/utils/pin_filters.dart';
import 'package:campus_assistant/widgets/map/pin_marker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 12, 14, 10);

MapPin _pin(
  String id, {
  String owner = 'me',
  bool isPublic = false,
  PinCategory category = PinCategory.meeting,
  DateTime? expires,
  String title = 'Pin',
}) => MapPin(
  id: id,
  ownerUid: owner,
  ownerName: 'Sara',
  title: title,
  category: category,
  x: 500,
  y: 800,
  isPublic: isPublic,
  createdAt: _now.subtract(Duration(minutes: int.parse(id))),
  expiresAt: expires,
);

void main() {
  group('pin visibility and filters', () {
    final mine = _pin('1');
    final minePublic = _pin('2', isPublic: true);
    final theirsPrivate = _pin('3', owner: 'other');
    final theirsPublic = _pin('4', owner: 'other', isPublic: true);
    final study = _pin('5', isPublic: true, category: PinCategory.study);
    final expired = _pin('6', isPublic: true, expires: _now);
    final all = [mine, minePublic, theirsPrivate, theirsPublic, study, expired];

    List<String> ids(MapFilter f, [String? uid = 'me']) =>
        visiblePins(all, f, uid, _now).map((p) => p.id).toList()..sort();

    test('others never see a private pin; expired pins are hidden', () {
      expect(ids(MapFilter.all), ['1', '2', '4', '5']);
      expect(ids(MapFilter.all, 'other'), ['2', '3', '4', '5']);
      expect(ids(MapFilter.all, null), ['2', '4', '5']);
    });

    test('each filter narrows the list', () {
      expect(ids(MapFilter.myPins), ['1', '2', '5']);
      expect(ids(MapFilter.publicPins), ['2', '4', '5']);
      expect(ids(MapFilter.studySpots), ['5']);
      expect(ids(MapFilter.buildings), isEmpty);
    });

    test('pins sort oldest first so new pins draw on top', () {
      final list = visiblePins(all, MapFilter.all, 'me', _now);
      expect(list.first.id, '5');
      expect(list.last.id, '1');
    });
  });

  test('event and lost pins expire, others never do', () {
    expect(
      MapPin.expiryFor(PinCategory.event, _now),
      _now.add(const Duration(hours: 24)),
    );
    expect(
      MapPin.expiryFor(PinCategory.lost, _now),
      _now.add(const Duration(days: 7)),
    );
    expect(MapPin.expiryFor(PinCategory.study, _now), isNull);
    expect(_pin('1', expires: _now).isExpired(_now), isTrue);
    expect(
      _pin('1', expires: _now.add(const Duration(minutes: 1))).isExpired(_now),
      isFalse,
    );
  });

  group('map search', () {
    test('finds buildings and rooms, ignoring case and spaces', () {
      expect(searchMap('new block', kShapes, []).first.title, 'New Block');
      final room = searchMap('g12', kShapes, []);
      expect(room.first.title, 'G12, New Block');
      final lab = searchMap('lab3', kShapes, []);
      expect(lab.first.title, 'Lab 3, Labs 1–6');
    });

    test('finds pins by title and caps results', () {
      final pins = [_pin('1', title: 'Group study table', isPublic: true)];
      final results = searchMap('study', kShapes, pins);
      expect(results.any((r) => r.pin != null), isTrue);
      expect(searchMap('a', kShapes, pins, limit: 3).length, 3);
      expect(searchMap('', kShapes, pins), isEmpty);
      expect(searchMap('zzzzzz', kShapes, pins), isEmpty);
    });
  });

  testWidgets('map shows pins, search box and filters, and filter hides pins', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final service = PinService(
      source: Stream.value([_pin('1', isPublic: true, title: 'Study table')]),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MapScreen(pinService: service, clock: () => _now),
      ),
    );
    await tester.pumpAndSettle();

    // Signed out: the public pin shows.
    expect(find.byType(PinMarker), findsOneWidget);
    expect(find.text('Search buildings, rooms, pins'), findsOneWidget);
    expect(find.text('My pins'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsWidgets);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Buildings'));
    await tester.pumpAndSettle();
    expect(find.byType(PinMarker), findsNothing);
  });
}
