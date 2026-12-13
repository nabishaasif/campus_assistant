import 'package:campus_assistant/models/cafe_location.dart';
import 'package:campus_assistant/models/cafe_order.dart';
import 'package:campus_assistant/models/order_status.dart';
import 'package:campus_assistant/models/review.dart';
import 'package:campus_assistant/screens/canteen/cafe_reviews_screen.dart';
import 'package:campus_assistant/screens/canteen/order_history_screen.dart';
import 'package:campus_assistant/screens/canteen/order_tracking_screen.dart';
import 'package:campus_assistant/services/order_history_service.dart';
import 'package:campus_assistant/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 12, 14, 12, 0);

CafeReceipt _receipt(
  String group,
  OrderStatus status, {
  CafeLocation cafe = CafeLocation.newCafe,
  int minutesAgo = 5,
}) => CafeReceipt(
  token: group.toUpperCase().padRight(5, 'X').substring(0, 5),
  customerName: 'Sara',
  note: '',
  lines: const [
    CafeReceiptLine(name: 'Zinger Burger', quantity: 2, unitPrice: 380),
    CafeReceiptLine(name: 'Chai', quantity: 1, unitPrice: 80),
  ],
  total: 840,
  preparationMinutes: 12,
  createdAt: _now.subtract(Duration(minutes: minutesAgo)),
  orderGroupId: group,
  status: status,
  cafe: cafe,
);

Review _review(int stars, {String id = 'a'}) => Review(
  id: id,
  cafe: CafeLocation.newCafe,
  studentUid: 'u',
  studentName: 'Sara',
  stars: stars,
  comment: stars == 5 ? 'Great burger' : '',
  createdAt: _now,
);

Widget _app(Widget home) => MaterialApp(theme: AppTheme.lightTheme, home: home);

void main() {
  group('OrderStatus', () {
    test('steps go placed, preparing, ready, collected and stop', () {
      expect(OrderStatus.placed.next, OrderStatus.preparing);
      expect(OrderStatus.preparing.next, OrderStatus.ready);
      expect(OrderStatus.ready.next, OrderStatus.collected);
      expect(OrderStatus.collected.next, isNull);
      expect(OrderStatus.collected.isActive, isFalse);
    });

    test('orders saved before statuses existed count as placed', () {
      expect(OrderStatus.fromName(null), OrderStatus.placed);
      expect(OrderStatus.fromName('nonsense'), OrderStatus.placed);
      expect(OrderStatus.fromName('ready'), OrderStatus.ready);
    });
  });

  test('review summary averages stars and formats the label', () {
    expect(ReviewSummary.of([]).label, 'No reviews yet');
    final s = ReviewSummary.of([_review(5), _review(4), _review(4)]);
    expect(s.count, 3);
    expect(s.average, closeTo(4.33, 0.01));
    expect(s.label, '4.3 (3)');
  });

  test('cafe keys, names and opening hours', () {
    expect(CafeLocation.desiCafe.key, 'desi');
    expect(CafeLocationInfo.fromKey('old'), CafeLocation.oldCafe);
    expect(CafeLocationInfo.fromKey('x'), isNull);
    final monNoon = DateTime(2026, 12, 14, 12);
    expect(CafeLocation.newCafe.isOpenAt(monNoon), isTrue);
    expect(CafeLocation.newCafe.isOpenAt(DateTime(2026, 12, 14, 18)), isFalse);
    expect(CafeLocation.newCafe.isOpenAt(DateTime(2026, 12, 13, 12)), isFalse);
  });

  test('receipts from all cafes merge newest first', () {
    final merged = mergeReceipts([
      [_receipt('a', OrderStatus.ready, minutesAgo: 30)],
      [_receipt('b', OrderStatus.placed, minutesAgo: 2)],
    ]);
    expect(merged.map((r) => r.orderGroupId), ['b', 'a']);
  });

  test('ready time comes from the longest preparation time', () {
    final r = _receipt('a', OrderStatus.placed, minutesAgo: 5);
    expect(r.readyAt, _now.add(const Duration(minutes: 7)));
  });

  testWidgets('tracking screen shows token, steps, ETA and bill', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        OrderTrackingScreen(
          order: const OrderRef(CafeLocation.newCafe, 'abcde'),
          history: OrderHistoryService(
            source: Stream.value([_receipt('abcde', OrderStatus.preparing)]),
          ),
          clock: () => _now,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('ABCDE'), findsOneWidget);
    expect(find.text('Ready in about 7 min'), findsOneWidget);
    expect(find.text('2 × Zinger Burger'), findsOneWidget);
    expect(find.text('Rs. 840'), findsOneWidget);
    expect(find.text('Rate this order'), findsNothing);
  });

  testWidgets('tracking screen says when the order is ready', (tester) async {
    await tester.pumpWidget(
      _app(
        OrderTrackingScreen(
          order: const OrderRef(CafeLocation.newCafe, 'abcde'),
          history: OrderHistoryService(
            source: Stream.value([_receipt('abcde', OrderStatus.ready)]),
          ),
          clock: () => _now,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('Your order is ready'), findsOneWidget);
  });

  testWidgets('history lists orders and an empty state when none', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        OrderHistoryScreen(
          history: OrderHistoryService(
            source: Stream.value([
              _receipt('abcde', OrderStatus.collected),
              _receipt('fghij', OrderStatus.ready, cafe: CafeLocation.oldCafe),
            ]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('My Orders'), findsOneWidget);
    expect(find.text('Old Cafe'), findsOneWidget);
    expect(find.text('Collected'), findsOneWidget);
    expect(find.text('Rate'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      _app(
        OrderHistoryScreen(
          history: OrderHistoryService(source: Stream.value(const [])),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No orders yet'), findsOneWidget);
  });

  testWidgets('reviews screen shows average and comments', (tester) async {
    await tester.pumpWidget(
      _app(
        CafeReviewsScreen(
          cafe: CafeLocation.newCafe,
          source: Stream.value([_review(5), _review(4, id: 'b')]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('4.5'), findsOneWidget);
    expect(find.text('2 reviews'), findsOneWidget);
    expect(find.text('Great burger'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      _app(
        CafeReviewsScreen(
          cafe: CafeLocation.newCafe,
          source: Stream.value(const []),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No reviews yet'), findsOneWidget);
  });
}
