import 'package:flutter/material.dart';

import '../navigation/app_navigation.dart';
import '../models/review.dart';
import '../services/canteen_service.dart';
import '../services/review_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';
import '../widgets/common/common.dart';

class SelectCafeScreen extends StatelessWidget {
  const SelectCafeScreen({super.key});

  // Each cafe: name, description, icon, icon-box color
  static const _cafes = [
    _Cafe(
      name: 'New Cafe',
      description: 'Modern dining & fast food',
      icon: Icons.restaurant,
      tone: StatusTone.info,
      route: AppRoutes.newCafe,
      location: CafeLocation.newCafe,
    ),
    _Cafe(
      name: 'Old Cafe',
      description: 'Classic snacks & beverages',
      icon: Icons.storefront_outlined,
      tone: StatusTone.warning,
      route: AppRoutes.oldCafe,
      location: CafeLocation.oldCafe,
    ),
    _Cafe(
      name: 'Desi Cafe',
      description: 'Traditional meals & chai',
      icon: Icons.rice_bowl_outlined,
      tone: StatusTone.success,
      route: AppRoutes.desiCafe,
      location: CafeLocation.desiCafe,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return AppShell(
      selectedTab: 2,
      selectedDrawerSection: 2,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
        children: [
          PageHeader(
            title: 'Select Cafe',
            subtitle: 'Choose a campus cafeteria to browse its menu',
            trailing: TextButton.icon(
              onPressed: () =>
                  Navigator.of(context).pushNamed(AppRoutes.orderHistory),
              icon: const Icon(Icons.receipt_long_outlined),
              label: const Text('My orders'),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final cafe in _cafes) _CafeCard(cafe: cafe),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }
}

/// One cafe: icon, name, description, open/closed badge and rating.
class _CafeCard extends StatefulWidget {
  const _CafeCard({required this.cafe});

  final _Cafe cafe;

  @override
  State<_CafeCard> createState() => _CafeCardState();
}

class _CafeCardState extends State<_CafeCard> {
  late final Stream<ReviewSummary> _summary = ReviewService().watchSummary(
    widget.cafe.location,
  );

  @override
  Widget build(BuildContext context) {
    final cafe = widget.cafe;
    final open = cafe.location.isOpenAt(DateTime.now());
    final (opens, closes) = cafe.location.hours;
    return StreamBuilder<ReviewSummary>(
      stream: _summary,
      builder: (context, snapshot) {
        final summary = snapshot.data ?? ReviewSummary.empty;
        return InfoCard(
          icon: cafe.icon,
          title: cafe.name,
          subtitle:
              '${cafe.description}\n'
              '${formatClock(opens)} to ${formatClock(closes)}'
              '${summary.hasReviews ? ' · ★ ${summary.average.toStringAsFixed(1)} (${summary.count})' : ''}',
          tone: cafe.tone,
          trailing: StatusBadge(
            label: open ? 'Open' : 'Closed',
            tone: open ? StatusTone.success : StatusTone.neutral,
            dense: true,
          ),
          onTap: () => Navigator.of(context).pushNamed(cafe.route),
        );
      },
    );
  }
}

class _Cafe {
  final String name;
  final String description;
  final IconData icon;
  final StatusTone tone;
  final String route;
  final CafeLocation location;

  const _Cafe({
    required this.name,
    required this.description,
    required this.icon,
    required this.tone,
    required this.route,
    required this.location,
  });
}
