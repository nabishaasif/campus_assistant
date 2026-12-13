import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/canteen_service.dart';
import '../widgets/canteen/order_style.dart';
import '../widgets/common/common.dart';

class CafeOrdersScreen extends StatefulWidget {
  const CafeOrdersScreen({
    super.key,
    required this.cafe,
    required this.cafeName,
  });

  final CafeLocation cafe;
  final String cafeName;

  @override
  State<CafeOrdersScreen> createState() => _CafeOrdersScreenState();
}

class _CafeOrdersScreenState extends State<CafeOrdersScreen> {
  final Set<String> _completing = {};
  late final _service = CanteenService(cafe: widget.cafe);

  /// Moves an order to its next step. Marking an order collected asks first,
  /// because that is the last step.
  Future<void> _advance(_CafeOrderGroup order) async {
    final next = order.status.next;
    if (next == null) return;
    if (next == OrderStatus.collected) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Mark as collected?'),
          content: Text(
            'Confirm bill #${order.token} for ${order.customerName} has been collected.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Collected'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    setState(() => _completing.add(order.id));
    try {
      await _service.advanceOrder(
        order.documents.map((doc) => doc.id).toList(),
        next,
      );
      _showMessage('Order #${order.token}: ${next.label}.');
    } catch (error) {
      _showMessage('Could not update order: $error');
    } finally {
      if (mounted) setState(() => _completing.remove(order.id));
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final stream = _service.watchOrders();

    return Scaffold(
      appBar: AppBar(title: Text('${widget.cafeName} Orders')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Could not load orders: ${snapshot.error}'),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final orders = _groupOrders(snapshot.data!.docs)
              .where((o) => o.status.isActive)
              .toList();
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  children: [
                    const Icon(Icons.receipt_long),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Current Orders',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    Chip(label: Text('${orders.length} Pending')),
                  ],
                ),
              ),
              Expanded(
                child: orders.isEmpty
                    ? const Center(child: Text('No pending orders'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: orders.length,
                        itemBuilder: (context, index) {
                          final order = orders[index];
                          return _OrderCard(
                            order: order,
                            isCompleting: _completing.contains(order.id),
                            onAdvance: () => _advance(order),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  OrderStatus _groupStatus(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
  ) {
    var status = OrderStatus.collected;
    for (final document in documents) {
      final line = OrderStatus.fromName(document.data()['status']);
      if (line.index < status.index) status = line;
    }
    return status;
  }

  List<_CafeOrderGroup> _groupOrders(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
  ) {
    final grouped =
        <String, List<QueryDocumentSnapshot<Map<String, dynamic>>>>{};
    for (final document in documents) {
      final data = document.data();
      final groupId = data['orderGroupId'];
      final groupKey = groupId is String && groupId.isNotEmpty
          ? groupId
          : document.id;
      grouped.putIfAbsent(groupKey, () => []).add(document);
    }

    final orders =
        grouped.entries.map((entry) {
          final first = entry.value.first.data();
          final token = first['token'];
          final customerName = first['customerName'];
          final items = entry.value.map((document) {
            final data = document.data();
            return _CafeOrderItem(
              name: data['itemName'] is String
                  ? data['itemName'] as String
                  : '',
              quantity: data['quantity'] is int ? data['quantity'] as int : 1,
              price: data['price'] is num
                  ? (data['price'] as num).toDouble()
                  : 0,
            );
          }).toList();
          final createdAt = first['createdAt'];
          return _CafeOrderGroup(
            id: entry.key,
            token: token is String
                ? token
                : entry.key
                      .substring(0, entry.key.length < 5 ? entry.key.length : 5)
                      .toUpperCase(),
            customerName: customerName is String ? customerName : 'Student',
            items: items,
            documents: entry.value,
            createdAt: createdAt is Timestamp ? createdAt.toDate() : null,
            status: _groupStatus(entry.value),
          );
        }).toList()..sort((a, b) {
          final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return bTime.compareTo(aTime);
        });
    return orders;
  }
}

class _CafeOrderGroup {
  const _CafeOrderGroup({
    required this.id,
    required this.token,
    required this.customerName,
    required this.items,
    required this.documents,
    required this.createdAt,
    required this.status,
  });

  final OrderStatus status;
  final String id;
  final String token;
  final String customerName;
  final List<_CafeOrderItem> items;
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> documents;
  final DateTime? createdAt;

  double get total => items.fold(0, (total, item) => total + item.total);
}

class _CafeOrderItem {
  const _CafeOrderItem({
    required this.name,
    required this.quantity,
    required this.price,
  });

  final String name;
  final int quantity;
  final double price;

  double get total => quantity * price;
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({
    required this.order,
    required this.isCompleting,
    required this.onAdvance,
  });

  final _CafeOrderGroup order;
  final bool isCompleting;
  final VoidCallback onAdvance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '#${order.token}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    order.customerName,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                if (order.createdAt != null)
                  Text(
                    _timeAgo(order.createdAt!),
                    style: theme.textTheme.bodySmall,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            for (final item in order.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: Text('${item.quantity}x ${item.name}')),
                    Text(formatRs(item.total)),
                  ],
                ),
              ),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Bill total'),
                Text(
                  formatRs(order.total),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                StatusBadge(
                  label: order.status.label,
                  tone: order.status.tone,
                  icon: order.status.icon,
                ),
                const Spacer(),
                if (order.status.next != null)
                  FilledButton.icon(
                    onPressed: isCompleting ? null : onAdvance,
                    icon: isCompleting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(order.status.next!.icon),
                    label: Text(_actionLabel(order.status.next!)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _actionLabel(OrderStatus next) => switch (next) {
    OrderStatus.preparing => 'Start preparing',
    OrderStatus.ready => 'Mark ready',
    OrderStatus.collected => 'Mark collected',
    OrderStatus.placed => 'Placed',
  };

  String _timeAgo(DateTime time) {
    final difference = DateTime.now().difference(time);
    if (difference.inMinutes < 1) return 'just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    return '${difference.inDays}d ago';
  }
}
