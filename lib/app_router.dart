import 'package:flutter/material.dart';

import 'admin_screens/edit_cafe_screen.dart';
import 'admin_screens/edit_dept_courses.dart';
import 'admin_screens/edit_notices_screen.dart';
import 'admin_screens/reported_pins_screen.dart';
import 'navigation/app_navigation.dart';
import 'screens/cafe_screen.dart';
import 'screens/canteen/cafe_reviews_screen.dart';
import 'screens/canteen/order_history_screen.dart';
import 'screens/canteen/order_tracking_screen.dart';
import 'screens/courses_timetable_screen.dart';
import 'screens/edit_courses_screen.dart';
import 'screens/edit_timetable_screen.dart';
import 'screens/map_screen.dart';
import 'models/notice.dart';
import 'screens/lost_found/lost_found_screen.dart';
import 'screens/lost_found/report_item_screen.dart';
import 'screens/notices/create_notice_screen.dart';
import 'screens/notices/notice_detail_screen.dart';
import 'screens/notices_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/profile_settings_screen.dart';
import 'screens/rooms/building_screen.dart';
import 'screens/rooms/free_rooms_screen.dart';
import 'screens/rooms/book_room_screen.dart';
import 'screens/rooms/manage_bookings_screen.dart';
import 'screens/rooms/room_detail_screen.dart';
import 'screens/select_cafe_screen.dart';
import 'services/canteen_service.dart';
import 'widgets/common/common.dart';

/// The one place that maps a route name to a screen.
///
/// `MaterialApp` calls [onGenerateRoute] for every named navigation. Later
/// steps add routes that carry arguments (a building id, an order id) by
/// reading `settings.arguments` here, which the plain `routes:` map cannot do.
///
/// The home route ('/') is not listed: it is `MaterialApp.home`, which shows
/// the splash screen and then picks a screen for the signed-in role.
abstract final class AppRouter {
  static final Map<String, WidgetBuilder> _routes = {
    // Bottom bar tabs
    AppRoutes.map: (_) => const MapScreen(),
    AppRoutes.canteen: (_) => const SelectCafeScreen(),
    AppRoutes.notices: (_) => const NoticesScreen(),
    AppRoutes.profile: (_) => const ProfileScreen(),

    // Student screens reached from Home or the drawer
    AppRoutes.courses: (_) => const CoursesScreen(),
    AppRoutes.editCourses: (_) => const EditCoursesScreen(),
    AppRoutes.editTimetable: (_) => const EditTimetableScreen(),
    AppRoutes.settings: (_) => const ProfileSettingsScreen(),
    AppRoutes.newCafe: (_) =>
        const CafeScreen(cafe: CafeLocation.newCafe, cafeName: 'New Cafe'),
    AppRoutes.oldCafe: (_) =>
        const CafeScreen(cafe: CafeLocation.oldCafe, cafeName: 'Old Cafe'),
    AppRoutes.desiCafe: (_) =>
        const CafeScreen(cafe: CafeLocation.desiCafe, cafeName: 'Desi Cafe'),

    AppRoutes.freeRooms: (_) => const FreeRoomsScreen(),
    AppRoutes.orderHistory: (_) => const OrderHistoryScreen(),
    AppRoutes.createNotice: (_) => const CreateNoticeScreen(),
    AppRoutes.lostFound: (_) => const LostFoundScreen(),
    AppRoutes.reportLostFound: (_) => const ReportItemScreen(),

    // Admin screens
    AppRoutes.adminDepartmentsCourses: (_) =>
        const EditDepartmentsCoursesScreen(),
    AppRoutes.adminNotices: (_) => const EditNoticesScreen(),
    AppRoutes.adminReportedPins: (_) => const ReportedPinsScreen(),
    AppRoutes.adminBookings: (_) => const ManageBookingsScreen(),
    AppRoutes.adminNewCafe: (_) =>
        const EditCafeScreen(cafe: CafeLocation.newCafe, cafeName: 'New Cafe'),
    AppRoutes.adminOldCafe: (_) =>
        const EditCafeScreen(cafe: CafeLocation.oldCafe, cafeName: 'Old Cafe'),
    AppRoutes.adminDesiCafe: (_) => const EditCafeScreen(
      cafe: CafeLocation.desiCafe,
      cafeName: 'Desi Cafe',
    ),
  };

  /// Screens that need an argument (an id) from `settings.arguments`.
  /// Return null when the argument is missing or the wrong type.
  static final Map<String, Widget? Function(Object?)> _argRoutes = {
    AppRoutes.building: (arg) =>
        arg is String ? BuildingScreen(buildingId: arg) : null,
    AppRoutes.adminBookRoom: (arg) =>
        BookRoomScreen(initialRoomId: arg is String ? arg : null),
    AppRoutes.room: (arg) =>
        arg is String ? RoomDetailScreen(roomId: arg) : null,
    AppRoutes.orderTracking: (arg) =>
        arg is OrderRef ? OrderTrackingScreen(order: arg) : null,
    AppRoutes.noticeDetail: (arg) =>
        arg is Notice ? NoticeDetailScreen(notice: arg) : null,
    AppRoutes.cafeReviews: (arg) =>
        arg is CafeLocation ? CafeReviewsScreen(cafe: arg) : null,
  };

  /// True when [name] has a screen registered here.
  static bool isKnown(String? name) =>
      _routes.containsKey(name) || _argRoutes.containsKey(name);

  /// Every registered route name, for tests and debugging.
  static Iterable<String> get routeNames => _routes.keys;

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final argScreen = _argRoutes[settings.name]?.call(settings.arguments);
    final builder =
        _routes[settings.name] ??
        (argScreen == null ? (_) => const _NotFoundScreen() : (_) => argScreen);
    // Keep `settings` so ModalRoute.of(context)?.settings.name still works
    // (AppNavigation.goTo uses it to avoid reopening the current tab).
    return MaterialPageRoute<void>(builder: builder, settings: settings);
  }
}

class _NotFoundScreen extends StatelessWidget {
  const _NotFoundScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Page not found')),
      body: EmptyState(
        icon: Icons.explore_off_outlined,
        title: 'We could not find that page',
        message: 'It may have moved. Go back and try again.',
        actionLabel: 'Go back',
        onAction: () => Navigator.of(context).maybePop(),
      ),
    );
  }
}
