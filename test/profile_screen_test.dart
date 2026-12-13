import 'package:campus_assistant/models/map_pin.dart';
import 'package:campus_assistant/models/notice.dart';
import 'package:campus_assistant/models/review.dart';
import 'package:campus_assistant/models/student_profile.dart';
import 'package:campus_assistant/navigation/app_navigation.dart';
import 'package:campus_assistant/screens/profile_screen.dart';
import 'package:campus_assistant/services/notice_service.dart';
import 'package:campus_assistant/services/order_history_service.dart';
import 'package:campus_assistant/services/pin_service.dart';
import 'package:campus_assistant/services/review_service.dart';
import 'package:campus_assistant/theme/app_theme.dart';
import 'package:campus_assistant/widgets/student_profile_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Reviews extends ReviewService {
  @override
  Stream<List<Review>> watchMine(String uid) => Stream.value(const []);
}

Notice _post(String id, String? uid) => Notice(
  id: id,
  title: 't$id',
  body: 'b',
  category: 'General',
  isOfficial: false,
  author: 'Sara',
  createdAt: DateTime(2026, 12, 1),
  authorUid: uid,
);

Future<void> _pump(
  WidgetTester tester,
  StudentProfile profile, {
  Future<void> Function()? onSignOut,
}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    StudentProfileScope(
      profile: profile,
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        initialRoute: '/profile',
        routes: {
          AppRoutes.home: (_) => const Text('home page'),
          '/profile': (_) => ProfileScreen(
            orderService: OrderHistoryService(source: Stream.value(const [])),
            pinService: PinService(source: Stream.value(<MapPin>[])),
            noticeService: NoticeService(
              source: Stream.value([_post('1', 'u1'), _post('2', 'other')]),
            ),
            reviewService: _Reviews(),
            onSignOut: onSignOut,
          ),
        },
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

void main() {
  const student = StudentProfile(
    uid: 'u1',
    name: 'Sara Khan',
    email: 'sara@x.com',
    role: 'student',
    studentId: 'FA22-BCS-001',
    departmentCode: 'CS',
    semester: 5,
  );

  testWidgets('student sees details, stats and activity links', (tester) async {
    await _pump(tester, student);
    expect(find.text('Sara Khan'), findsOneWidget);
    expect(find.text('Student'), findsOneWidget);
    expect(find.text('5th semester'), findsOneWidget);
    expect(find.text('FA22-BCS-001'), findsOneWidget);
    // Orders 0, Pins 0, Posts 1 (only mine), Reviews 0.
    expect(find.text('1'), findsOneWidget);
    expect(find.text('0'), findsNWidgets(3));
    expect(find.text('My orders'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('admin sees no student activity', (tester) async {
    await _pump(
      tester,
      const StudentProfile(
        uid: 'a1',
        name: 'Admin',
        email: 'a@x.com',
        role: 'admin',
      ),
    );
    expect(find.text('Administrator'), findsOneWidget);
    expect(find.text('My orders'), findsNothing);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('sign out asks for confirmation', (tester) async {
    var signedOut = false;
    await _pump(tester, student, onSignOut: () async => signedOut = true);
    final button = find.widgetWithText(OutlinedButton, 'Sign out');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(signedOut, isFalse);

    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
    await tester.pumpAndSettle();
    expect(signedOut, isTrue);
    expect(find.text('home page'), findsOneWidget);
  });

  test('role labels', () {
    expect(ProfileScreen.roleLabel('desicafemanager'), 'Desi Cafe manager');
  });
}
