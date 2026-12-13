import 'package:flutter/material.dart';

abstract final class AppRoutes {
  static const home = '/';
  static const map = '/map';
  static const courses = '/courses';
  static const editCourses = '/courses/edit';
  static const editTimetable = '/courses/timetable/edit';
  static const settings = '/settings';
  static const profile = '/profile';
  static const building = '/building';
  static const room = '/room';
  static const freeRooms = '/rooms/free';
  static const orderHistory = '/orders';
  static const orderTracking = '/order';
  static const cafeReviews = '/cafe/reviews';
  static const canteen = '/canteen';
  static const newCafe = '/canteen/new';
  static const oldCafe = '/canteen/old';
  static const desiCafe = '/canteen/desi';
  static const lostFound = '/lost-found';
  static const reportLostFound = '/lost-found/new';
  static const notices = '/notices';
  static const noticeDetail = '/notice';
  static const createNotice = '/notices/new';
  static const adminNewCafe = '/admin/canteen';
  static const adminOldCafe = '/admin/canteen/old';
  static const adminDesiCafe = '/admin/canteen/desi';
  static const adminNotices = '/admin/notices';
  static const adminBookRoom = '/admin/book-room';
  static const adminBookings = '/admin/bookings';
  static const adminReportedPins = '/admin/reported-pins';
  static const adminDepartmentsCourses = '/admin/departments-courses';
}

class AppNavigation {
  static const tabRoutes = [
    AppRoutes.home,
    AppRoutes.map,
    AppRoutes.canteen,
    AppRoutes.notices,
    AppRoutes.profile,
  ];

  static void goTo(BuildContext context, String route) {
    if (ModalRoute.of(context)?.settings.name == route) return;

    final navigator = Navigator.of(context);
    if (route == AppRoutes.home) {
      navigator.popUntil((existingRoute) => existingRoute.isFirst);
      return;
    }

    navigator.pushNamedAndRemoveUntil(
      route,
      (existingRoute) => existingRoute.isFirst,
    );
  }
}
