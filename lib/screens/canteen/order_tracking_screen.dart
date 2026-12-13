import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/cafe_location.dart';
import '../../models/cafe_order.dart';
import '../../models/order_status.dart';
import '../../models/review.dart';
import '../../services/order_history_service.dart';
import '../../services/review_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/canteen/order_status_stepper.dart';
import '../../widgets/canteen/token_ticket.dart';
import '../../widgets/common/common.dart';
import '../../widgets/student_profile_scope.dart';
import 'rate_order.dart';

/// One order: pickup token with QR, live status steps, the estimated ready
/// time, the bill, and a Rate button once collected.
class OrderTrackingScreen extends StatefulWidget {
  const OrderTrackingScreen({
    super.key,
    required this.order,
    this.history,
    this.reviews,
    this.clock = DateTime.now,
  });

  final OrderRef order;
  final OrderHistoryService? history;
  final ReviewService? reviews;
  final DateTime Function() clock;

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  Stream<List<CafeReceipt>>? _stream;
  String? _uid;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    // Keep the "ready in N min" text fresh.
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = StudentProfileScope.of(context);
    if (_stream == null || _uid != profile?.uid) {
      _uid = profile?.uid;
      _stream = (widget.history ?? OrderHistoryService()).watch(_uid);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Your order')),
      body: StreamBuilder<List<CafeReceipt>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) return ErrorState(error: snapshot.error);
          if (!snapshot.hasData) return const LoadingSkeleton(itemCount: 3);
          final matches = snapshot.data!.where(
            (r) => r.orderGroupId == widget.order.orderGroupId,
          );
          if (matches.isEmpty) {
            return const EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'Order not found',
              message: 'It may belong to another account.',
            );
          }
          return _content(matches.first);
        },
      ),
    );
  }

  String _statusText(CafeReceipt r) {
    switch (r.status) {
      case OrderStatus.placed:
      case OrderStatus.preparing:
        final left = r.readyAt.difference(widget.clock()).inMinutes;
        return left <= 0
            ? 'Almost ready. Stay close to the counter.'
            : 'Ready in about ${formatMinutes(left)}';
      case OrderStatus.ready:
        return 'Your order is ready. Show your token at the counter.';
      case OrderStatus.collected:
        return 'Collected. Enjoy your meal!';
    }
  }

  Widget _content(CafeReceipt receipt) {
    final cafe = widget.order.cafe;
    final profile = StudentProfileScope.of(context);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.margin),
      children: [
        TokenTicket(token: receipt.token, cafeName: cafe.displayName),
        const SizedBox(height: AppSpacing.md),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                OrderStatusStepper(status: receipt.status),
                const SizedBox(height: AppSpacing.md),
                Text(
                  _statusText(receipt),
                  style: context.textStyles.titleSmall,
                ),
              ],
            ),
          ),
        ),
        const SectionHeader(title: 'Order details'),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              children: [
                for (final line in receipt.lines)
                  _row('${line.quantity} × ${line.name}', formatRs(line.total)),
                const Divider(height: AppSpacing.lg),
                _row('Total', formatRs(receipt.total), bold: true),
                if (receipt.note.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Note: ${receipt.note}',
                      style: context.textStyles.bodySmall,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (receipt.status == OrderStatus.collected) ...[
          const SizedBox(height: AppSpacing.md),
          _rateButton(receipt, profile?.uid),
        ],
      ],
    );
  }

  Widget _rateButton(CafeReceipt receipt, String? uid) {
    final service = widget.reviews ?? ReviewService();
    if (uid == null) return const SizedBox.shrink();
    return StreamBuilder<List<Review>>(
      stream: service.watchMine(uid),
      builder: (context, snapshot) {
        final mine = snapshot.data
            ?.where((r) => r.id == receipt.orderGroupId)
            .toList();
        if (mine != null && mine.isNotEmpty) {
          return Text(
            'You rated this order ${mine.first.stars} out of 5. Thank you!',
            textAlign: TextAlign.center,
            style: context.textStyles.bodyMedium,
          );
        }
        return FilledButton.icon(
          onPressed: snapshot.hasData
              ? () => rateOrder(
                  context,
                  receipt: receipt,
                  profile: StudentProfileScope.of(context),
                  service: service,
                )
              : null,
          icon: const Icon(Icons.star_outline),
          label: const Text('Rate this order'),
        );
      },
    );
  }

  Widget _row(String left, String right, {bool bold = false}) {
    final style = bold ? context.textStyles.titleSmall : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(left, style: style)),
          Text(right, style: style),
        ],
      ),
    );
  }
}
