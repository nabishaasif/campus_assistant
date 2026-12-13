import 'menu_item.dart';

/// One menu item in the cart together with how many the student wants.
class CartLine {
  const CartLine({required this.item, required this.quantity});

  final CanteenMenuItem item;
  final int quantity;

  double get total => item.price * quantity;
}
