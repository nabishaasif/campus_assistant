import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Read-only stars for an average such as 4.3 (shown as 4 full, 1 empty).
class RatingStars extends StatelessWidget {
  const RatingStars({super.key, required this.value, this.size = 18});

  final double value;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = context.campus.warning.onContainer;
    return Semantics(
      label: '${value.toStringAsFixed(1)} out of 5 stars',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            Icon(
              value >= i
                  ? Icons.star
                  : value >= i - 0.5
                  ? Icons.star_half
                  : Icons.star_border,
              size: size,
              color: color,
            ),
        ],
      ),
    );
  }
}

/// Five tappable stars to pick a rating from 1 to 5.
class RatingInput extends StatelessWidget {
  const RatingInput({super.key, required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final color = context.campus.warning.onContainer;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          IconButton(
            tooltip: '$i star${i == 1 ? '' : 's'}',
            iconSize: 36,
            onPressed: () => onChanged(i),
            icon: Icon(
              value >= i ? Icons.star : Icons.star_border,
              color: color,
            ),
          ),
      ],
    );
  }
}
