import 'package:flutter/material.dart';

import '../../models/order_status.dart';
import '../../theme/app_theme.dart';

/// Colour and icon for each order status.
extension OrderStatusStyle on OrderStatus {
  StatusTone get tone => switch (this) {
    OrderStatus.placed => StatusTone.info,
    OrderStatus.preparing => StatusTone.warning,
    OrderStatus.ready => StatusTone.success,
    OrderStatus.collected => StatusTone.neutral,
  };

  IconData get icon => switch (this) {
    OrderStatus.placed => Icons.receipt_long_outlined,
    OrderStatus.preparing => Icons.soup_kitchen_outlined,
    OrderStatus.ready => Icons.notifications_active_outlined,
    OrderStatus.collected => Icons.check_circle_outline,
  };
}
