import 'package:campus_assistant/app_router.dart';
import 'package:campus_assistant/navigation/app_navigation.dart';
import 'package:campus_assistant/theme/app_theme.dart';
import 'package:campus_assistant/widgets/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every bottom bar tab except Home has a registered screen', () {
    expect(AppNavigation.tabRoutes, hasLength(5));
    expect(AppNavigation.tabRoutes.first, AppRoutes.home);
    for (final route in AppNavigation.tabRoutes.skip(1)) {
      expect(AppRouter.isKnown(route), isTrue, reason: route);
    }
  });

  test('every AppRoutes constant is registered or is the home route', () {
    const all = [
      AppRoutes.map,
      AppRoutes.courses,
      AppRoutes.editCourses,
      AppRoutes.editTimetable,
      AppRoutes.settings,
      AppRoutes.profile,
      AppRoutes.canteen,
      AppRoutes.newCafe,
      AppRoutes.oldCafe,
      AppRoutes.desiCafe,
      AppRoutes.notices,
      AppRoutes.adminNewCafe,
      AppRoutes.adminOldCafe,
      AppRoutes.adminDesiCafe,
      AppRoutes.adminNotices,
      AppRoutes.adminDepartmentsCourses,
      AppRoutes.freeRooms,
      AppRoutes.building,
      AppRoutes.room,
      AppRoutes.noticeDetail,
      AppRoutes.createNotice,
      AppRoutes.lostFound,
      AppRoutes.adminBookRoom,
      AppRoutes.adminBookings,
      AppRoutes.reportLostFound,
    ];
    for (final route in all) {
      expect(AppRouter.isKnown(route), isTrue, reason: route);
    }
    expect(AppRouter.isKnown(AppRoutes.home), isFalse);
  });

  testWidgets('an unknown route shows the not-found page', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        onGenerateRoute: AppRouter.onGenerateRoute,
        initialRoute: '/does-not-exist',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('We could not find that page'), findsOneWidget);
  });

  testWidgets('the bottom bar shows five tabs and opens the tapped one', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const AppShell(
          selectedTab: 0,
          selectedDrawerSection: 0,
          child: Text('home body'),
        ),
        routes: {
          AppRoutes.notices: (_) => const AppShell(
            selectedTab: 3,
            selectedDrawerSection: 3,
            child: Text('notices body'),
          ),
        },
      ),
    );
    for (final label in ['Home', 'Map', 'Canteen', 'Notices', 'Profile']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.text('Courses'), findsNothing);

    await tester.tap(find.text('Notices'));
    await tester.pumpAndSettle();
    expect(find.text('notices body'), findsOneWidget);
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 3);
  });
}
