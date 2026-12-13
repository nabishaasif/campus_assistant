import 'package:flutter/material.dart';

import '../../models/order_status.dart';
import 'order_style.dart';
import '../../theme/app_theme.dart';

/// The four order steps in a row: Placed, Preparing, Ready, Collected.
/// Finished steps are filled, the current step is highlighted.
class OrderStatusStepper extends StatelessWidget {
  const OrderStatusStepper({super.key, required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final done = context.campus.success.onContainer;
    final todo = context.colors.outlineVariant;
    return Semantics(
      label: 'Order status: ${status.label}',
      excludeSemantics: true,
      child: Row(
        children: [
          for (final step in OrderStatus.values) ...[
            Expanded(
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 3,
                          color: step.index == 0
                              ? Colors.transparent
                              : step.index <= status.index
                              ? done
                              : todo,
                        ),
                      ),
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: step.index <= status.index
                              ? done
                              : context.colors.surface,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: step.index <= status.index ? done : todo,
                            width: 2,
                          ),
                        ),
                        child: Icon(
                          step.index < status.index ||
                                  step == OrderStatus.collected &&
                                      status == step
                              ? Icons.check
                              : step.icon,
                          size: 15,
                          color: step.index <= status.index
                              ? context.colors.surface
                              : context.colors.onSurfaceVariant,
                        ),
                      ),
                      Expanded(
                        child: Container(
                          height: 3,
                          color: step.index == OrderStatus.values.length - 1
                              ? Colors.transparent
                              : step.index < status.index
                              ? done
                              : todo,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    step.label.split(' ').first,
                    style: context.textStyles.labelMedium?.copyWith(
                      fontWeight: step == status
                          ? FontWeight.w800
                          : FontWeight.w500,
                      color: step == status
                          ? context.colors.onSurface
                          : context.colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
