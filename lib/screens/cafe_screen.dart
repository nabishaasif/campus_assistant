import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/review.dart';
import '../navigation/app_navigation.dart';
import '../services/canteen_service.dart';
import '../services/review_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';
import '../widgets/cafe_order_dialog.dart';
import '../widgets/canteen/menu_item_image.dart';
import '../widgets/canteen/order_style.dart';
import '../widgets/canteen/rating_stars.dart';
import '../widgets/common/common.dart';

class CafeScreen extends StatefulWidget {
  const CafeScreen({super.key, required this.cafe, required this.cafeName});

  final CafeLocation cafe;
  final String cafeName;

  @override
  State<CafeScreen> createState() => _CafeScreenState();
}

class _CafeScreenState extends State<CafeScreen> {
  late final CanteenService _service;
  final _complaintController = TextEditingController();
  late final Stream<List<CanteenMenuItem>> _menuStream;

  final Map<String, CartLine> _cart = {};
  String _selectedType = 'all';
  String _search = '';
  late final Stream<ReviewSummary> _summary = ReviewService().watchSummary(
    widget.cafe,
  );
  bool _isSendingComplaint = false;
  bool _isPlacingOrder = false;

  List<CartLine> get _cartLines => _cart.values.toList();

  int get _cartCount =>
      _cart.values.fold<int>(0, (sum, line) => sum + line.quantity);

  double get _cartTotal =>
      _cart.values.fold<double>(0, (sum, line) => sum + line.total);

  @override
  void initState() {
    super.initState();
    _service = CanteenService(cafe: widget.cafe);
    _menuStream = _service.watchMenu();
  }

  @override
  void dispose() {
    _complaintController.dispose();
    super.dispose();
  }

  Future<void> _submitComplaint() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      _showMessage('Sign in to submit a complaint.');
      return;
    }
    if (_complaintController.text.trim().isEmpty) {
      _showMessage('Write your complaint first.');
      return;
    }

    setState(() => _isSendingComplaint = true);
    try {
      await _service.submitComplaint(
        uid: uid,
        complaint: _complaintController.text,
      );
      if (!mounted) return;
      _complaintController.clear();
      _showMessage('Complaint submitted.');
    } catch (error) {
      _showMessage('Could not submit complaint: $error');
    } finally {
      if (mounted) setState(() => _isSendingComplaint = false);
    }
  }

  void _addToCart(CanteenMenuItem item) {
    if (!_cart.containsKey(item.id) &&
        _cart.length >= CanteenService.maxDistinctItemsPerOrder) {
      _showMessage(
        'An order can contain at most '
        '${CanteenService.maxDistinctItemsPerOrder} different items.',
      );
      return;
    }
    final current = _cart[item.id]?.quantity ?? 0;
    if (current >= CanteenService.maxQuantityPerItem) {
      _showMessage(
        'You can order at most ${CanteenService.maxQuantityPerItem} '
        'of one item.',
      );
      return;
    }
    setState(
      () => _cart[item.id] = CartLine(item: item, quantity: current + 1),
    );
  }

  void _removeFromCart(CanteenMenuItem item) {
    final current = _cart[item.id]?.quantity ?? 0;
    setState(() {
      if (current <= 1) {
        _cart.remove(item.id);
      } else {
        _cart[item.id] = CartLine(item: item, quantity: current - 1);
      }
    });
  }

  Future<void> _placeOrder() async {
    final lines = _cartLines;
    if (lines.isEmpty) {
      _showMessage('Add items to your cart first.');
      return;
    }
    final details = await showCafeCartOrderDialog(context, lines);
    if (details == null || !mounted) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      _showMessage('Sign in to place an order.');
      return;
    }

    setState(() => _isPlacingOrder = true);
    CafeReceipt? receipt;
    try {
      receipt = await _service.placeCartOrder(
        uid: uid,
        lines: lines,
        customerName: details.customerName,
        note: details.note,
      );
    } catch (error) {
      _showMessage('Could not place order: $error');
    } finally {
      if (mounted) setState(() => _isPlacingOrder = false);
    }

    if (receipt == null || !mounted) return;
    setState(() {
      _cart.clear();
    });
    _showMessage('Order placed. Your token is ${receipt.token}.');
    if (!mounted) return;
    await Navigator.of(context).pushNamed(
      AppRoutes.orderTracking,
      arguments: OrderRef(widget.cafe, receipt.orderGroupId),
    );
  }

  Future<void> _showTokens() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      _showMessage('Sign in to view your tokens.');
      return;
    }
    final receiptsStream = _service.watchReceipts(uid);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetContext).size.height * 0.8,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Text(
                'Your tokens',
                style: AppTheme.paragraph.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              StreamBuilder<List<CafeReceipt>>(
                stream: receiptsStream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text('Could not load tokens: ${snapshot.error}'),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final receipts = snapshot.data!
                      .where((r) => r.status.isActive)
                      .toList();
                  if (receipts.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'No active tokens. Place an order to get one.',
                      ),
                    );
                  }
                  return Column(
                    children: receipts
                        .map(
                          (receipt) => _ReceiptCard(
                            receipt: receipt,
                            cafeName: widget.cafeName,
                          ),
                        )
                        .toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      selectedTab: 2,
      selectedDrawerSection: 2,
      showBackButton: true,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PageHeader(title: widget.cafeName),
                _ratingRow(),
                const SizedBox(height: AppSpacing.sm),
                AppSearchField(
                  hintText: 'Search the menu',
                  onChanged: (text) => setState(() => _search = text),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _categorySelector(),
          Expanded(
            child: StreamBuilder<List<CanteenMenuItem>>(
              stream: _menuStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ListView(
                    padding: const EdgeInsets.all(AppSpacing.margin),
                    children: [
                      ErrorState(
                        title: 'Could not load the menu',
                        error: snapshot.error,
                        compact: true,
                      ),
                      _complaintBox(),
                    ],
                  );
                }
                if (!snapshot.hasData) {
                  return const LoadingSkeleton(itemCount: 5, itemHeight: 84);
                }

                final query = _search.toLowerCase();
                final items = snapshot.data!
                    .where(
                      (item) =>
                          (_selectedType == 'all' ||
                              item.type == _selectedType) &&
                          item.name.toLowerCase().contains(query),
                    )
                    .toList();
                return ListView(
                  padding: const EdgeInsets.all(AppSpacing.margin),
                  children: [
                    if (items.isEmpty)
                      EmptyState(
                        icon: Icons.restaurant_menu,
                        title: _search.isEmpty
                            ? 'Nothing in this category'
                            : 'No dishes match "$_search"',
                        message: 'Try another category or search word.',
                        compact: true,
                      )
                    else
                      ...items.map(_foodCard),
                    _complaintBox(),
                  ],
                );
              },
            ),
          ),
          _orderBar(),
        ],
      ),
    );
  }

  Widget _ratingRow() {
    return StreamBuilder<ReviewSummary>(
      stream: _summary,
      builder: (context, snapshot) {
        final summary = snapshot.data ?? ReviewSummary.empty;
        final open = widget.cafe.isOpenAt(DateTime.now());
        return Row(
          children: [
            StatusBadge(
              label: open ? 'Open' : 'Closed',
              tone: open ? StatusTone.success : StatusTone.neutral,
              dense: true,
            ),
            const SizedBox(width: AppSpacing.sm),
            if (summary.hasReviews) ...[
              RatingStars(value: summary.average, size: 16),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(summary.label, style: context.textStyles.bodySmall),
            ),
            const Spacer(),
            TextButton(
              onPressed: () =>
                  Navigator.of(context)
                      .pushNamed(AppRoutes.cafeReviews, arguments: widget.cafe),
              child: const Text('Reviews'),
            ),
          ],
        );
      },
    );
  }

  Widget _categorySelector() {
    return FilterChipBar<String>(
      selected: _selectedType,
      onSelected: (value) => setState(() => _selectedType = value),
      options: const [
        FilterOption(value: 'all', label: 'All'),
        FilterOption(value: 'fast food', label: 'Fast Food'),
        FilterOption(value: 'desi', label: 'Desi'),
        FilterOption(value: 'beverage', label: 'Beverage'),
      ],
    );
  }

  Widget _foodCard(CanteenMenuItem item) {
    final soldOut = !item.isAvailable;
    return Opacity(
      opacity: soldOut ? 0.6 : 1,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _showItem(item),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.gutterSm),
            child: Row(
              children: [
                MenuItemImage(item: item, dimmed: soldOut),
                const SizedBox(width: AppSpacing.gutterSm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.name, style: context.textStyles.titleMedium),
                      const SizedBox(height: 4),
                      Text(
                        formatRs(item.price),
                        style: context.textStyles.titleSmall?.copyWith(
                          color: context.colors.brightness == Brightness.dark
                              ? context.colors.onSurface
                              : context.colors.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_categoryLabel(item.type)} • '
                        'about ${item.preparationMinutes} min',
                        style: context.textStyles.bodySmall,
                      ),
                      if (soldOut) ...[
                        const SizedBox(height: 6),
                        const StatusBadge(
                          label: 'Sold out',
                          tone: StatusTone.danger,
                          dense: true,
                        ),
                      ],
                    ],
                  ),
                ),
                if (!soldOut) _quantityControl(item),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Bigger picture and details of one item, with an Add button.
  void _showItem(CanteenMenuItem item) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.margin,
            0,
            AppSpacing.margin,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: MenuItemImage(
                  item: item,
                  size: null,
                  dimmed: !item.isAvailable,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(item.name, style: sheet.textStyles.titleLarge),
              const SizedBox(height: 4),
              Text(
                '${formatRs(item.price)} • ${_categoryLabel(item.type)} • '
                'about ${item.preparationMinutes} min',
                style: sheet.textStyles.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              FilledButton.icon(
                onPressed: !item.isAvailable || _isPlacingOrder
                    ? null
                    : () {
                        Navigator.pop(sheet);
                        _addToCart(item);
                      },
                icon: const Icon(Icons.add_shopping_cart),
                label: Text(item.isAvailable ? 'Add to cart' : 'Sold out'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _quantityControl(CanteenMenuItem item) {
    final quantity = _cart[item.id]?.quantity ?? 0;
    final add = _circleButton(
      icon: Icons.add,
      tooltip: 'Add to cart',
      onPressed: _isPlacingOrder ? null : () => _addToCart(item),
    );
    if (quantity == 0) return add;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _circleButton(
          icon: Icons.remove,
          tooltip: 'Remove one',
          onPressed: _isPlacingOrder ? null : () => _removeFromCart(item),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text('$quantity', style: context.textStyles.titleMedium),
        ),
        add,
      ],
    );
  }

  Widget _circleButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
  }) {
    return IconButton.filled(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon),
    );
  }

  Widget _orderBar() {
    final label = _cartCount == 0
        ? 'Place Order'
        : 'Place Order ($_cartCount) • ${formatRs(_cartTotal)}';
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.margin,
        10,
        AppSpacing.margin,
        12,
      ),
      decoration: BoxDecoration(
        color: context.campus.card,
        border: Border(top: BorderSide(color: context.campus.cardBorder)),
      ),
      child: Row(
        children: [
          OutlinedButton.icon(
            onPressed: _showTokens,
            icon: const Icon(Icons.confirmation_number_outlined),
            label: const Text('Token'),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(
              onPressed: (_cartCount == 0 || _isPlacingOrder)
                  ? null
                  : _placeOrder,
              child: _isPlacingOrder
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(label, overflow: TextOverflow.ellipsis),
            ),
          ),
        ],
      ),
    );
  }

  Widget _complaintBox() {
    return Card(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.report_problem_outlined,
                  color: context.campus.warning.onContainer,
                ),
                const SizedBox(width: 8),
                Text('Canteen Complaint', style: context.textStyles.titleSmall),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _complaintController,
              maxLines: 3,
              minLines: 1,
              decoration: InputDecoration(
                hintText: 'Describe your complaint...',
                suffixIcon: IconButton(
                  tooltip: 'Submit complaint',
                  onPressed: _isSendingComplaint ? null : _submitComplaint,
                  icon: _isSendingComplaint
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _categoryLabel(String type) {
    return switch (type) {
      'fast food' => 'Fast Food',
      'desi' => 'Desi',
      'beverage' => 'Beverage',
      _ => type,
    };
  }
}

/// A token card shown in the "Your tokens" sheet. Tap it to open the full
/// order tracking page.
class _ReceiptCard extends StatelessWidget {
  const _ReceiptCard({required this.receipt, required this.cafeName});

  final CafeReceipt receipt;
  final String cafeName;

  @override
  Widget build(BuildContext context) {
    final time = TimeOfDay.fromDateTime(receipt.createdAt).format(context);
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.gutterSm),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: receipt.cafe == null
            ? null
            : () {
                Navigator.pop(context);
                Navigator.of(context).pushNamed(
                  AppRoutes.orderTracking,
                  arguments: OrderRef(receipt.cafe!, receipt.orderGroupId),
                );
              },
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Column(
                  children: [
                    Text(
                      'TOKEN',
                      style: context.textStyles.labelMedium?.copyWith(
                        letterSpacing: 2,
                      ),
                    ),
                    Text(
                      receipt.token,
                      style: context.textStyles.displaySmall?.copyWith(
                        letterSpacing: 4,
                      ),
                    ),
                    Text(cafeName, style: context.textStyles.bodySmall),
                    const SizedBox(height: AppSpacing.sm),
                    StatusBadge(
                      label: receipt.status.label,
                      tone: receipt.status.tone,
                      icon: receipt.status.icon,
                    ),
                  ],
                ),
              ),
              const Divider(height: 24),
              _row(context, 'Name', receipt.customerName, bold: true),
              const SizedBox(height: 8),
              for (final line in receipt.lines)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: _row(
                    context,
                    '${line.quantity} × ${line.name}',
                    formatRs(line.total),
                  ),
                ),
              const Divider(height: 20),
              _row(context, 'Total', formatRs(receipt.total), bold: true),
              if (receipt.note.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Note: ${receipt.note}',
                  style: context.textStyles.bodySmall,
                ),
              ],
              const SizedBox(height: 8),
              Text(
                'Placed at $time • about ${receipt.preparationMinutes} min '
                'preparation',
                style: context.textStyles.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(
    BuildContext context,
    String left,
    String right, {
    bool bold = false,
  }) {
    final style = bold ? context.textStyles.titleSmall : null;
    return Row(
      children: [
        Expanded(child: Text(left, style: style)),
        const SizedBox(width: 12),
        Text(right, style: style),
      ],
    );
  }
}
