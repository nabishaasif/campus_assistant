import 'package:campus_assistant/data/sample_schedule.dart';
import 'package:campus_assistant/navigation/app_navigation.dart';
import 'package:campus_assistant/screens/rooms/building_screen.dart';
import 'package:campus_assistant/screens/rooms/free_rooms_screen.dart';
import 'package:campus_assistant/services/room_service.dart';
import 'package:campus_assistant/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Monday 10:30 AM.
DateTime _clock() => DateTime(2026, 12, 14, 10, 30);

RoomService _service() => RoomService(source: Stream.value(sampleSchedule));

void main() {
  testWidgets('building screen shows rooms, summary and opens a room', (
    tester,
  ) async {
    String? opened;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: BuildingScreen(
          buildingId: 'new_block',
          service: _service(),
          clock: _clock,
        ),
        onGenerateRoute: (settings) {
          opened = '${settings.name}:${settings.arguments}';
          return MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('room page')),
          );
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('New Block'), findsWidgets);
    expect(find.textContaining('rooms free now'), findsOneWidget);
    expect(find.text('Ground floor'), findsOneWidget);
    expect(find.text('G1'), findsOneWidget);

    await tester.tap(find.text('G1'));
    await tester.pumpAndSettle();
    expect(opened, '${AppRoutes.room}:new_block__G1');
  });

  testWidgets('Free filter hides rooms that are in class', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: BuildingScreen(
          buildingId: 'new_block',
          service: _service(),
          clock: _clock,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final before = find.textContaining('In class').evaluate().length;
    expect(before, greaterThan(0));

    await tester.tap(find.widgetWithText(ChoiceChip, 'Free'));
    await tester.pumpAndSettle();
    expect(find.text('In class'), findsNothing);
  });

  testWidgets('unknown building shows an error state', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: BuildingScreen(
          buildingId: 'nope',
          service: _service(),
          clock: _clock,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Building not found'), findsOneWidget);
  });

  testWidgets('free rooms screen lists only free rooms', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: FreeRoomsScreen(service: _service(), clock: _clock),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Free Rooms'), findsOneWidget);
    expect(find.textContaining('Free until'), findsWidgets);
    expect(find.textContaining('In class'), findsNothing);
  });
}
