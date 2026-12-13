import 'cafe_location.dart';
import 'order_status.dart';

// What a student gets back after placing an order.

/// One line printed on a receipt (snapshot of name/price at order time).
class CafeReceiptLine {
  const CafeReceiptLine({
    required this.name,
    required this.quantity,
    required this.unitPrice,
  });

  final String name;
  final int quantity;
  final double unitPrice;

  double get total => unitPrice * quantity;
}

/// The token/bill generated after an order is placed.
class CafeReceipt {
  const CafeReceipt({
    required this.token,
    required this.customerName,
    required this.note,
    required this.lines,
    required this.total,
    required this.preparationMinutes,
    required this.createdAt,
    this.orderGroupId = '',
    this.status = OrderStatus.placed,
    this.cafe,
  });

  final String token;
  final String customerName;
  final String note;
  final List<CafeReceiptLine> lines;
  final double total;

  /// Longest preparation time among the ordered items.
  final int preparationMinutes;
  final DateTime createdAt;

  /// Identifies the order across its line documents (also the review id).
  final String orderGroupId;
  final OrderStatus status;

  /// Which cafe the order was placed at, when known.
  final CafeLocation? cafe;

  /// When the food should be ready, from the longest preparation time.
  DateTime get readyAt => createdAt.add(Duration(minutes: preparationMinutes));

  CafeReceipt copyWith({OrderStatus? status, CafeLocation? cafe}) =>
      CafeReceipt(
        token: token,
        customerName: customerName,
        note: note,
        lines: lines,
        total: total,
        preparationMinutes: preparationMinutes,
        createdAt: createdAt,
        orderGroupId: orderGroupId,
        status: status ?? this.status,
        cafe: cafe ?? this.cafe,
      );
}

/// Points to one order: which cafe, and its order group id.
class OrderRef {
  const OrderRef(this.cafe, this.orderGroupId);

  final CafeLocation cafe;
  final String orderGroupId;
}
