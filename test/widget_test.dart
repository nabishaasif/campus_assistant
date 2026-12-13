// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:campus_assistant/admin_screens/admin_home.dart';
import 'package:campus_assistant/navigation/app_navigation.dart';
import 'package:campus_assistant/services/canteen_service.dart';
import 'package:campus_assistant/screens/map_screen.dart';
import 'package:campus_assistant/screens/select_cafe_screen.dart';
import 'package:campus_assistant/theme/app_theme.dart';
import 'package:campus_assistant/widgets/app_shell.dart';
import 'package:campus_assistant/widgets/cafe_order_dialog.dart';

void main() {
  testWidgets('Admin cafe options open their matching editors', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const AdminDashboardScreen(),
        routes: {
          AppRoutes.adminNewCafe: (_) =>
              const _AdminCafeEditorTestScreen(name: 'New Cafe editor'),
          AppRoutes.adminOldCafe: (_) =>
              const _AdminCafeEditorTestScreen(name: 'Old Cafe editor'),
          AppRoutes.adminDesiCafe: (_) =>
              const _AdminCafeEditorTestScreen(name: 'Desi Cafe editor'),
        },
      ),
    );

    final title = tester.widget<Text>(find.text('Campus Assistant'));
    expect(title.style?.color, Colors.white);
    expect(title.style?.fontWeight, FontWeight.bold);

    for (final cafe in ['New', 'Old', 'Desi']) {
      await tester.tap(find.text('Edit $cafe Cafe Information'));
      await tester.pumpAndSettle();
      expect(find.text('$cafe Cafe editor'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('Home, map, courses, and canteen navigation works', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildNavigationTestApp());

    expect(find.text('Upcoming Lecture'), findsOneWidget);
    await tester.tap(find.text('Courses and Time Table'));
    await tester.pumpAndSettle();
    expect(find.text('Courses & Timetable'), findsOneWidget);

    await tester.tap(find.text('Map').last);
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);

    await tester.tap(find.text('Canteen').last);
    await tester.pumpAndSettle();
    expect(find.text('Select Cafe'), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Upcoming Lecture'), findsOneWidget);
  });

  testWidgets('The shared drawer is available on every primary screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildNavigationTestApp());

    Future<void> verifyDrawer() async {
      await tester.tap(find.byIcon(Icons.menu).first);
      await tester.pumpAndSettle();
      expect(find.text('Account'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
    }

    await verifyDrawer();
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    await verifyDrawer();
    await tester.tap(find.text('Map').last);
    await tester.pumpAndSettle();
    await verifyDrawer();
    await tester.tap(find.text('Canteen').last);
    await tester.pumpAndSettle();
    await verifyDrawer();
  });

  testWidgets('Edit Courses opens the course editor and can return', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildNavigationTestApp());
    await tester.tap(find.text('Courses and Time Table'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Edit Courses'));
    await tester.pumpAndSettle();
    expect(find.text('Register a New Course'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Courses & Timetable'), findsOneWidget);
  });

  testWidgets('Edit Timetable opens from Courses & Timetable', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildNavigationTestApp());
    await tester.tap(find.text('Courses and Time Table'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Edit Timetable'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Timetable Screen'), findsOneWidget);
  });

  testWidgets('Settings opens from the drawer', (WidgetTester tester) async {
    await tester.pumpWidget(_buildNavigationTestApp());
    await tester.tap(find.byIcon(Icons.menu).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings & Preferences'));
    await tester.pumpAndSettle();
    expect(find.text('Settings Screen'), findsOneWidget);
  });

  testWidgets('Canteen expands to cafe links in the drawer', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildNavigationTestApp());
    await tester.tap(find.byIcon(Icons.menu).first);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.chevron_right).first);
    await tester.pumpAndSettle();
    expect(find.text('New Cafe'), findsOneWidget);
    expect(find.text('Old Cafe'), findsOneWidget);
    expect(find.text('Desi Cafe'), findsOneWidget);

    await tester.tap(find.text('Old Cafe'));
    await tester.pumpAndSettle();
    expect(find.text('Old Cafe route'), findsOneWidget);
  });

  testWidgets('Cafe selector cards navigate to their matching cafe', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildNavigationTestApp());
    await tester.tap(find.text('Canteen').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Desi Cafe'));
    await tester.pumpAndSettle();
    expect(find.text('Desi Cafe route'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Select Cafe'), findsOneWidget);
  });

  testWidgets('Order dialog keeps its controllers alive through dismissal', (
    WidgetTester tester,
  ) async {
    CafeOrderDetails? result;
    const item = CanteenMenuItem(
      id: 'item-1',
      name: 'Tea',
      price: 2,
      preparationMinutes: 5,
      type: 'beverage',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showCafeOrderDialog(context, item);
            },
            child: const Text('Open order dialog'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open order dialog'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Ada');
    await tester.tap(find.text('Place Order'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(result?.customerName, 'Ada');
  });

  testWidgets('Courses & Timetable still expands in the drawer', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildNavigationTestApp());
    await tester.tap(find.byIcon(Icons.menu).first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Courses & Timetable'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Courses'), findsOneWidget);
    expect(find.text('Edit Timetable'), findsOneWidget);
    expect(find.text('Exam Schedule'), findsNothing);
  });

  testWidgets('Only one expandable drawer section stays open at a time', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildNavigationTestApp());
    await tester.tap(find.byIcon(Icons.menu).first);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.chevron_right).first);
    await tester.pumpAndSettle();
    expect(find.text('New Cafe'), findsOneWidget);

    await tester.ensureVisible(find.text('Courses & Timetable'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Courses & Timetable'));
    await tester.pumpAndSettle();
    expect(find.text('New Cafe'), findsNothing);
    expect(find.text('Edit Courses'), findsOneWidget);

    await tester.ensureVisible(find.text('Canteen').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Canteen').last);
    await tester.pumpAndSettle();
    expect(find.text('Edit Courses'), findsNothing);
    expect(find.text('New Cafe'), findsOneWidget);
  });

  testWidgets('Drawer course actions open the matching editors', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildNavigationTestApp());
    await tester.tap(find.byIcon(Icons.menu).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Courses & Timetable'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit Courses'));
    await tester.pumpAndSettle();
    expect(find.text('Register a New Course'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.menu).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Courses & Timetable'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit Timetable'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Timetable Screen'), findsOneWidget);
  });
}

Widget _buildNavigationTestApp() {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: const _HomeRouteTestScreen(),
    routes: {
      AppRoutes.map: (_) => const MapScreen(),
      AppRoutes.courses: (_) => const _CoursesRouteTestScreen(),
      AppRoutes.editCourses: (_) => const _EditCoursesRouteTestScreen(),
      AppRoutes.editTimetable: (_) => const _EditTimetableRouteTestScreen(),
      AppRoutes.settings: (_) => const _SettingsRouteTestScreen(),
      AppRoutes.profile: (_) => const _SettingsRouteTestScreen(),
      AppRoutes.canteen: (_) => const SelectCafeScreen(),
      AppRoutes.newCafe: (_) => const _CafeRouteTestScreen(name: 'New Cafe'),
      AppRoutes.oldCafe: (_) => const _CafeRouteTestScreen(name: 'Old Cafe'),
      AppRoutes.desiCafe: (_) => const _CafeRouteTestScreen(name: 'Desi Cafe'),
    },
  );
}

class _HomeRouteTestScreen extends StatelessWidget {
  const _HomeRouteTestScreen();

  @override
  Widget build(BuildContext context) {
    return AppShell(
      selectedTab: 0,
      selectedDrawerSection: 0,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('Upcoming Lecture'),
          TextButton(
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.courses),
            child: const Text('Courses and Time Table'),
          ),
        ],
      ),
    );
  }
}

class _CoursesRouteTestScreen extends StatelessWidget {
  const _CoursesRouteTestScreen();

  @override
  Widget build(BuildContext context) {
    return AppShell(
      selectedTab: 2,
      selectedDrawerSection: 4,
      child: Column(
        children: [
          const Text('Courses & Timetable'),
          TextButton(
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRoutes.editCourses),
            child: const Text('Edit Courses'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRoutes.editTimetable),
            child: const Text('Edit Timetable'),
          ),
        ],
      ),
    );
  }
}

class _EditCoursesRouteTestScreen extends StatelessWidget {
  const _EditCoursesRouteTestScreen();

  @override
  Widget build(BuildContext context) {
    return const AppShell(
      selectedTab: 2,
      selectedDrawerSection: 4,
      child: Center(child: Text('Register a New Course')),
    );
  }
}

class _EditTimetableRouteTestScreen extends StatelessWidget {
  const _EditTimetableRouteTestScreen();

  @override
  Widget build(BuildContext context) {
    return const AppShell(
      selectedTab: 2,
      selectedDrawerSection: 4,
      child: Center(child: Text('Edit Timetable Screen')),
    );
  }
}

class _SettingsRouteTestScreen extends StatelessWidget {
  const _SettingsRouteTestScreen();

  @override
  Widget build(BuildContext context) {
    return const AppShell(
      selectedTab: 0,
      selectedDrawerSection: 0,
      child: Center(child: Text('Settings Screen')),
    );
  }
}

class _CafeRouteTestScreen extends StatelessWidget {
  const _CafeRouteTestScreen({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return AppShell(
      selectedTab: 3,
      selectedDrawerSection: 2,
      showBackButton: true,
      child: Center(child: Text('$name route')),
    );
  }
}

class _AdminCafeEditorTestScreen extends StatelessWidget {
  const _AdminCafeEditorTestScreen({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Center(child: Text(name)));
  }
}
