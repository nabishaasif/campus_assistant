import 'package:flutter/material.dart';

import '../../models/cafe_location.dart';
import '../../models/cafe_order.dart';
import '../../models/order_status.dart';
import '../../models/review.dart';
import '../../navigation/app_navigation.dart';
import '../../services/order_history_service.dart';
import '../../services/review_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/canteen/order_style.dart';
import '../../widgets/common/common.dart';
import '../../widgets/student_profile_scope.dart';
import 'rate_order.dart';

/// All of the student's orders from every cafe, newest first.
class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key, this.history, this.reviews});

  final OrderHistoryService? history;
  final ReviewService? reviews;

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  Stream<List<CafeReceipt>>? _stream;
  Stream<List<Review>>? _myReviews;
  String? _uid;

  @override
  Widget build(BuildContext context) {
    final profile = StudentProfileScope.of(context);
    if (_stream == null || _uid != profile?.uid) {
      _uid = profile?.uid;
      _stream = (widget.history ?? OrderHistoryService()).watch(_uid);
      _myReviews = _uid == null
          ? Stream.value(const <Review>[])
          : (widget.reviews ?? ReviewService()).watchMine(_uid!);
    }
    return AppShell(
      selectedTab: 2,
      selectedDrawerSection: 2,
      showBackButton: true,
      child: StreamBuilder<List<CafeReceipt>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) return ErrorState(error: snapshot.error);
          if (!snapshot.hasData) return const LoadingSkeleton();
          final orders = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
            children: [
              const PageHeader(
                title: 'My Orders',
                subtitle: 'Track pickups and rate what you ate',
              ),
              if (orders.isEmpty)
                EmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'No orders yet',
                  message: 'Order from a campus cafe and it will show up here.',
                  actionLabel: 'Browse cafes',
                  onAction: () =>
                      AppNavigation.goTo(context, AppRoutes.canteen),
                ),
              if (orders.isNotEmpty)
                StreamBuilder<List<Review>>(
                  stream: _myReviews,
                  builder: (context, reviewSnapshot) {
                    final rated = {
                      for (final r in reviewSnapshot.data ?? const <Review>[])
                        r.id: r.stars,
                    };
                    return Column(
                      children: [
                        for (final order in orders)
                          _OrderCard(
                            order: order,
                            stars: rated[order.orderGroupId],
                            onRate: () => rateOrder(
                              context,
                              receipt: order,
                              profile: profile,
                              service: widget.reviews,
                            ),
                          ),
                      ],
                    );
                  },
                ),
              const SizedBox(height: AppSpacing.lg),
            ],
          );
        },
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({
    required this.order,
    required this.stars,
    required this.onRate,
  });

  final CafeReceipt order;
  final int? stars;
  final VoidCallback onRate;

  @override
  Widget build(BuildContext context) {
    final cafe = order.cafe;
    final items = order.lines
        .map((l) => l.quantity > 1 ? '${l.name} ×${l.quantity}' : l.name)
        .join(', ');
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: cafe == null
            ? null
            : () => Navigator.of(context).pushNamed(
                AppRoutes.orderTracking,
                arguments: OrderRef(cafe, order.orderGroupId),
              ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      cafe?.displayName ?? 'Cafe',
                      style: context.textStyles.titleMedium,
                    ),
                  ),
                  StatusBadge(
                    label: order.status.label,
                    tone: order.status.tone,
                    icon: order.status.icon,
                    dense: true,
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                'Token ${order.token} · ${timeAgo(order.createdAt)}',
                style: context.textStyles.bodySmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(items, maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Text(
                    formatRs(order.total),
                    style: context.textStyles.titleSmall,
                  ),
                  const Spacer(),
                  if (order.status == OrderStatus.collected)
                    stars != null
                        ? Text(
                            'You rated $stars ★',
                            style: context.textStyles.bodySmall,
                          )
                        : TextButton.icon(
                            onPressed: onRate,
                            icon: const Icon(Icons.star_outline, size: 18),
                            label: const Text('Rate'),
                          ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
