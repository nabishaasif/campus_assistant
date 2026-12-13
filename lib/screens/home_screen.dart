import 'package:flutter/material.dart';

import '../models/cafe_location.dart';
import '../models/cafe_order.dart';
import '../models/notice.dart';
import '../models/student_profile.dart';
import '../navigation/app_navigation.dart';
import '../services/notice_service.dart';
import '../services/order_history_service.dart';
import '../theme/app_theme.dart';
import '../utils/notice_filters.dart';
import '../widgets/app_shell.dart';
import '../widgets/common/common.dart';
import '../widgets/home/home_cards.dart';
import '../widgets/home/upcoming_lecture_card.dart';
import '../widgets/notices/notice_card.dart';
import '../widgets/student_profile_scope.dart';

/// The student dashboard: what matters right now, then shortcuts.
///
/// Order: greeting, urgent notice, next class, active order, quick actions,
/// latest notices, cafes today.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.noticeService,
    this.orderService,
    this.clock = DateTime.now,
  });

  /// Replaced by tests.
  final NoticeService? noticeService;
  final OrderHistoryService? orderService;
  final DateTime Function() clock;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final Stream<List<Notice>> _notices =
      (widget.noticeService ?? NoticeService()).watch();
  Stream<List<CafeReceipt>>? _orders;
  String? _ordersUid;

  Stream<List<CafeReceipt>> _ordersFor(String? uid) {
    if (_orders == null || _ordersUid != uid) {
      _ordersUid = uid;
      _orders = (widget.orderService ?? OrderHistoryService()).watch(uid);
    }
    return _orders!;
  }

  void _open(String route, {Object? arguments}) =>
      Navigator.of(context).pushNamed(route, arguments: arguments);

  @override
  Widget build(BuildContext context) {
    final profile = StudentProfileScope.of(context);
    final now = widget.clock();
    return AppShell(
      selectedTab: 0,
      selectedDrawerSection: 0,
      child: StreamBuilder<List<Notice>>(
        stream: _notices,
        builder: (context, noticeSnap) {
          final notices = noticeSnap.data ?? const <Notice>[];
          final urgent = urgentBanner(notices, now);
          final latest = visibleNotices(notices).take(3).toList();
          // A plain scroll view (not a lazy ListView) so the order stream's
          // subscriber is never disposed and recreated while scrolling.
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.margin,
              AppSpacing.md,
              AppSpacing.margin,
              AppSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (profile != null) _Greeting(profile: profile, now: now),
                if (urgent != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  UrgentNoticeBanner(
                    notice: urgent,
                    onTap: () =>
                        _open(AppRoutes.noticeDetail, arguments: urgent),
                  ),
                ],
                UpcomingLectureCard(
                  key: const ValueKey('lecture'),
                  userId: profile?.uid,
                ),
                _activeOrder(profile),
                SectionHeader(
                  title: 'Quick Actions',
                  // Flexible so a narrow screen shortens the label instead
                  // of overflowing the header row.
                  trailing: Flexible(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        'Campus Utilities',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textStyles.labelMedium?.copyWith(
                          color: context.colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
                _quickActions(notices, now),
                SectionHeader(
                  title: 'Latest notices',
                  actionLabel: 'See all',
                  onAction: () =>
                      AppNavigation.goTo(context, AppRoutes.notices),
                ),
                if (!noticeSnap.hasData && !noticeSnap.hasError)
                  const Padding(
                    padding: EdgeInsets.all(AppSpacing.lg),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (latest.isEmpty)
                  const EmptyState(
                    icon: Icons.campaign_outlined,
                    title: 'No notices yet',
                    compact: true,
                  )
                else
                  for (final n in latest)
                    NoticeCard(
                      notice: n,
                      now: now,
                      onTap: () => _open(AppRoutes.noticeDetail, arguments: n),
                    ),
                const SectionHeader(title: 'Cafes today'),
                Row(
                  children: [
                    for (final cafe in CafeLocation.values) ...[
                      Expanded(
                        child: CafeOpenTile(
                          cafe: cafe,
                          now: now,
                          onTap: () =>
                              AppNavigation.goTo(context, AppRoutes.canteen),
                        ),
                      ),
                      if (cafe != CafeLocation.values.last)
                        const SizedBox(width: AppSpacing.sm),
                    ],
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _activeOrder(StudentProfile? profile) {
    if (profile == null || profile.role != 'student') {
      return const SizedBox.shrink();
    }
    return StreamBuilder<List<CafeReceipt>>(
      // Keyed so the stream is not re-listened when the banner above appears.
      key: const ValueKey('active-order'),
      stream: _ordersFor(profile.uid),
      builder: (context, snap) {
        final active = (snap.data ?? const <CafeReceipt>[])
            .where((r) => r.status.isActive)
            .toList();
        if (active.isEmpty) return const SizedBox.shrink();
        final order = active.first;
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: ActiveOrderCard(
            receipt: order,
            onTap: () {
              final cafe = order.cafe;
              if (cafe == null || order.orderGroupId.isEmpty) {
                _open(AppRoutes.orderHistory);
              } else {
                _open(
                  AppRoutes.orderTracking,
                  arguments: OrderRef(cafe, order.orderGroupId),
                );
              }
            },
          ),
        );
      },
    );
  }

  Widget _quickActions(List<Notice> notices, DateTime now) {
    final openCafes = CafeLocation.values.where((c) => c.isOpenAt(now)).length;
    final newNotices = notices
        .where((n) => now.difference(n.createdAt) <= const Duration(days: 7))
        .length;
    final actions = [
      QuickActionCard(
        icon: Icons.calendar_month_outlined,
        title: 'Timetable',
        subtitle: 'Classes & courses',
        accent: QuickActionAccent.purple,
        onTap: () => AppNavigation.goTo(context, AppRoutes.courses),
      ),
      QuickActionCard(
        icon: Icons.restaurant,
        title: 'Campus Canteen',
        subtitle: openCafes == 0
            ? 'All cafes closed now'
            : '$openCafes of ${CafeLocation.values.length} cafes open',
        accent: QuickActionAccent.blue,
        onTap: () => AppNavigation.goTo(context, AppRoutes.canteen),
      ),
      QuickActionCard(
        icon: Icons.meeting_room_outlined,
        title: 'Free Rooms',
        subtitle: 'Find an empty room',
        accent: QuickActionAccent.blue,
        onTap: () => _open(AppRoutes.freeRooms),
      ),
      QuickActionCard(
        icon: Icons.campaign_outlined,
        title: 'Official Notices',
        subtitle: newNotices == 0
            ? 'No new updates'
            : '$newNotices new this week',
        accent: QuickActionAccent.pink,
        onTap: () => AppNavigation.goTo(context, AppRoutes.notices),
      ),
      QuickActionCard(
        icon: Icons.receipt_long_outlined,
        title: 'My Orders',
        subtitle: 'Track & history',
        accent: QuickActionAccent.pink,
        onTap: () => _open(AppRoutes.orderHistory),
      ),
      QuickActionCard(
        icon: Icons.work_outline,
        title: 'Lost & Found',
        subtitle: 'Report or find items',
        accent: QuickActionAccent.purple,
        onTap: () => _open(AppRoutes.lostFound),
      ),
    ];
    // Rows of two equal-height cards. Not a fixed-ratio grid, so large
    // system text sizes grow the card instead of overflowing it.
    return Column(
      children: [
        for (var i = 0; i < actions.length; i += 2) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: actions[i]),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: i + 1 < actions.length
                      ? actions[i + 1]
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.profile, required this.now});

  final StudentProfile profile;
  final DateTime now;

  String get _greeting {
    if (now.hour < 12) return 'Good morning';
    if (now.hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final semester = profile.semester;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$_greeting, ${profile.name}',
          style: context.textStyles.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            if (profile.departmentCode != null)
              StatusBadge(
                label: profile.departmentCode!,
                tone: StatusTone.info,
              ),
            if (profile.studentId != null)
              StatusBadge(label: profile.studentId!, tone: StatusTone.neutral),
            if (semester != null)
              StatusBadge(
                label: '${ordinal(semester)} semester',
                tone: StatusTone.neutral,
              ),
          ],
        ),
      ],
    );
  }
}

/// 1 -> "1st", 2 -> "2nd", 11 -> "11th".
String ordinal(int value) {
  if (value % 100 >= 11 && value % 100 <= 13) return '${value}th';
  return switch (value % 10) {
    1 => '${value}st',
    2 => '${value}nd',
    3 => '${value}rd',
    _ => '${value}th',
  };
}
