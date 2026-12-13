import 'package:campus_assistant/models/cafe_location.dart';
import 'package:campus_assistant/models/cafe_order.dart';
import 'package:campus_assistant/models/notice.dart';
import 'package:campus_assistant/models/order_status.dart';
import 'package:campus_assistant/models/student_profile.dart';
import 'package:campus_assistant/screens/home_screen.dart';
import 'package:campus_assistant/services/notice_service.dart';
import 'package:campus_assistant/services/order_history_service.dart';
import 'package:campus_assistant/theme/app_theme.dart';
import 'package:campus_assistant/widgets/student_profile_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Monday 10:30 AM.
final _now = DateTime(2026, 12, 14, 10, 30);

Notice _notice(String id, String title, String category, int hoursAgo) =>
    Notice(
      id: id,
      title: title,
      body: 'Body of $title',
      category: category,
      isOfficial: true,
      author: 'admin',
      createdAt: _now.subtract(Duration(hours: hoursAgo)),
    );

CafeReceipt _order(OrderStatus status) => CafeReceipt(
  token: 'abc12',
  customerName: 'Sara',
  note: '',
  lines: const [],
  total: 400,
  preparationMinutes: 10,
  createdAt: _now,
  orderGroupId: 'abc12xyz',
  status: status,
  cafe: CafeLocation.newCafe,
);

Future<void> _pump(
  WidgetTester tester, {
  List<Notice> notices = const [],
  List<CafeReceipt> orders = const [],
  Size size = const Size(800, 2400),
  ThemeMode themeMode = ThemeMode.light,
  double textScale = 1,
}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    StudentProfileScope(
      profile: const StudentProfile(
        uid: 'u1',
        name: 'Sara',
        email: 's@x.com',
        role: 'student',
        departmentCode: 'CS',
        semester: 3,
      ),
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: themeMode,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: HomeScreen(
          noticeService: NoticeService(source: Stream.value(notices)),
          orderService: OrderHistoryService(source: Stream.value(orders)),
          clock: () => _now,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('shows greeting, quick actions, notices and cafes', (
    tester,
  ) async {
    await _pump(
      tester,
      notices: [_notice('a', 'Exam schedule', 'Academic', 2)],
    );
    expect(find.text('Good morning, Sara'), findsOneWidget);
    expect(find.text('3rd semester'), findsOneWidget);
    expect(find.text('Quick Actions'), findsOneWidget);
    expect(find.text('Campus Utilities'), findsOneWidget);
    expect(find.text('Free Rooms'), findsOneWidget);
    expect(find.text('Official Notices'), findsOneWidget);
    expect(find.text('1 new this week'), findsOneWidget);
    expect(find.text('Exam schedule'), findsOneWidget);
    expect(find.text('Cafes today'), findsOneWidget);
    expect(find.text('URGENT'), findsNothing);
  });

  testWidgets('shows the urgent banner and the active order', (tester) async {
    await _pump(
      tester,
      notices: [_notice('u', 'Campus closed tomorrow', 'Urgent', 1)],
      orders: [_order(OrderStatus.ready)],
    );
    expect(find.text('URGENT'), findsOneWidget);
    expect(find.text('Your order is ready!'), findsOneWidget);
  });

  testWidgets('collected orders are not shown as active', (tester) async {
    await _pump(tester, orders: [_order(OrderStatus.collected)]);
    expect(find.textContaining('Order ABC12'), findsNothing);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('quick actions fit a small phone with large text ($mode)', (
      tester,
    ) async {
      await _pump(
        tester,
        size: const Size(360, 2400),
        themeMode: mode,
        textScale: 1.3,
      );
      for (final title in [
        'Timetable',
        'Campus Canteen',
        'Free Rooms',
        'Official Notices',
        'My Orders',
        'Lost & Found',
      ]) {
        expect(find.text(title), findsOneWidget);
      }
      expect(find.text('No new updates'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  test('ordinal suffixes', () {
    expect(ordinal(1), '1st');
    expect(ordinal(2), '2nd');
    expect(ordinal(3), '3rd');
    expect(ordinal(4), '4th');
    expect(ordinal(11), '11th');
    expect(ordinal(22), '22nd');
  });
}
