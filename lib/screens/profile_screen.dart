import 'package:flutter/material.dart';

import '../models/cafe_order.dart';
import '../models/map_pin.dart';
import '../models/notice.dart';
import '../models/review.dart';
import '../models/student_profile.dart';
import '../navigation/app_navigation.dart';
import '../services/auth_service.dart';
import '../services/notice_service.dart';
import '../services/order_history_service.dart';
import '../services/pin_service.dart';
import '../services/review_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';
import '../widgets/common/common.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/student_profile_scope.dart';
import 'home_screen.dart' show ordinal;

/// The Profile tab: who you are, your activity, settings and sign out.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    this.orderService,
    this.pinService,
    this.noticeService,
    this.reviewService,
    this.onSignOut,
  });

  /// Replaced by tests.
  final OrderHistoryService? orderService;
  final PinService? pinService;
  final NoticeService? noticeService;
  final ReviewService? reviewService;
  final Future<void> Function()? onSignOut;

  static String roleLabel(String role) => switch (role) {
    'student' => 'Student',
    'admin' => 'Administrator',
    'newcafemanager' => 'New Cafe manager',
    'oldcafemanager' => 'Old Cafe manager',
    'desicafemanager' => 'Desi Cafe manager',
    _ => role,
  };

  @override
  Widget build(BuildContext context) {
    final profile = StudentProfileScope.of(context);
    return AppShell(
      selectedTab: 4,
      selectedDrawerSection: 0,
      child: profile == null
          ? const EmptyState(
              icon: Icons.person_outline,
              title: 'You are signed out',
              message: 'Sign in to see your profile.',
            )
          : _Body(screen: this, profile: profile),
    );
  }

  Future<void> _signOut(BuildContext context) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('You will need to sign in again to continue.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await (onSignOut ?? AuthService().logout)();
      navigator.pushNamedAndRemoveUntil(AppRoutes.home, (route) => false);
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Sign out failed: $error')),
      );
    }
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.screen, required this.profile});

  final ProfileScreen screen;
  final StudentProfile profile;

  @override
  Widget build(BuildContext context) {
    final isStudent = profile.role == 'student';
    final semester = profile.semester;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.margin),
      children: [
        Center(child: ProfileAvatar(profile: profile, radius: 44)),
        const SizedBox(height: AppSpacing.md),
        Text(
          profile.name,
          textAlign: TextAlign.center,
          style: context.textStyles.headlineSmall,
        ),
        const SizedBox(height: 4),
        Text(
          profile.email,
          textAlign: TextAlign.center,
          style: context.textStyles.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            StatusBadge(
              label: ProfileScreen.roleLabel(profile.role),
              tone: isStudent ? StatusTone.info : StatusTone.warning,
              icon: isStudent ? Icons.school_outlined : Icons.badge_outlined,
            ),
            if (profile.studentId != null)
              StatusBadge(label: profile.studentId!, tone: StatusTone.neutral),
            if (profile.departmentCode != null)
              StatusBadge(
                label: profile.departmentCode!,
                tone: StatusTone.neutral,
              ),
            if (semester != null)
              StatusBadge(
                label: '${ordinal(semester)} semester',
                tone: StatusTone.neutral,
              ),
          ],
        ),
        if (isStudent) ...[
          const SizedBox(height: AppSpacing.lg),
          _Stats(screen: screen, uid: profile.uid),
        ],
        const SizedBox(height: AppSpacing.lg),
        if (isStudent) ...[
          _Tile(
            icon: Icons.receipt_long_outlined,
            title: 'My orders',
            subtitle: 'Track and review your canteen orders',
            onTap: () =>
                Navigator.of(context).pushNamed(AppRoutes.orderHistory),
          ),
          _Tile(
            icon: Icons.push_pin_outlined,
            title: 'My pins',
            subtitle: 'Open the map to see your pins',
            onTap: () => AppNavigation.goTo(context, AppRoutes.map),
          ),
          _Tile(
            icon: Icons.campaign_outlined,
            title: 'My posts',
            subtitle: 'Your announcements on the notice board',
            onTap: () => AppNavigation.goTo(context, AppRoutes.notices),
          ),
        ],
        _Tile(
          icon: Icons.settings_outlined,
          title: 'Settings',
          subtitle: 'Profile photo, theme and semester',
          onTap: () => Navigator.of(context).pushNamed(AppRoutes.settings),
        ),
        _Tile(
          icon: Icons.info_outline,
          title: 'About',
          subtitle: 'Campus Assistant',
          onTap: () => showAboutDialog(
            context: context,
            applicationName: 'Campus Assistant',
            applicationVersion: '1.0.0',
            children: const [
              Text(
                'A campus companion for COMSATS Wah: map, rooms, canteen '
                'orders and notices in one app.',
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          onPressed: () => screen._signOut(context),
          icon: const Icon(Icons.logout),
          label: const Text('Sign out'),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.gutterSm),
      child: ListTile(
        leading: Icon(icon, color: context.colors.primary),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

/// Four counters: orders, pins, posts and reviews.
class _Stats extends StatefulWidget {
  const _Stats({required this.screen, required this.uid});

  final ProfileScreen screen;
  final String uid;

  @override
  State<_Stats> createState() => _StatsState();
}

class _StatsState extends State<_Stats> {
  // Created once so the live queries are not restarted on every rebuild.
  late final _orders = (widget.screen.orderService ?? OrderHistoryService())
      .watch(widget.uid);
  late final _pins = (widget.screen.pinService ?? PinService()).watchVisible(
    widget.uid,
  );
  late final _notices = (widget.screen.noticeService ?? NoticeService())
      .watch();
  late final _reviews = (widget.screen.reviewService ?? ReviewService())
      .watchMine(widget.uid);

  @override
  Widget build(BuildContext context) {
    final uid = widget.uid;
    return Row(
      children: [
        _Stat<CafeReceipt>(
          label: 'Orders',
          stream: _orders,
          count: (list) => list.length,
        ),
        _Stat<MapPin>(
          label: 'Pins',
          stream: _pins,
          count: (list) => list.where((p) => p.ownerUid == uid).length,
        ),
        _Stat<Notice>(
          label: 'Posts',
          stream: _notices,
          count: (list) => list.where((n) => n.authorUid == uid).length,
        ),
        _Stat<Review>(
          label: 'Reviews',
          stream: _reviews,
          count: (list) => list.length,
        ),
      ],
    );
  }
}

class _Stat<T> extends StatelessWidget {
  const _Stat({required this.label, required this.stream, required this.count});

  final String label;
  final Stream<List<T>> stream;
  final int Function(List<T>) count;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: StreamBuilder<List<T>>(
        stream: stream,
        builder: (context, snap) {
          final value = snap.hasData ? '${count(snap.data!)}' : '–';
          return Column(
            children: [
              Text(value, style: context.textStyles.headlineSmall),
              Text(label, style: context.textStyles.labelMedium),
            ],
          );
        },
      ),
    );
  }
}
