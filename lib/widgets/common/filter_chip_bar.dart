import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// One option in a [FilterChipBar].
class FilterOption<T> {
  const FilterOption({required this.value, required this.label, this.icon});

  final T value;
  final String label;
  final IconData? icon;
}

/// A horizontally scrolling row of pill chips with one selected value.
///
/// ```dart
/// FilterChipBar<String>(
///   options: const [
///     FilterOption(value: 'all', label: 'All'),
///     FilterOption(value: 'desi', label: 'Desi'),
///   ],
///   selected: _type,
///   onSelected: (value) => setState(() => _type = value),
/// )
/// ```
class FilterChipBar<T> extends StatelessWidget {
  const FilterChipBar({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
  });

  final List<FilterOption<T>> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: padding,
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final option = options[index];
          final isSelected = option.value == selected;
          return ChoiceChip(
            label: Text(option.label),
            avatar: option.icon == null
                ? null
                : Icon(
                    option.icon,
                    size: 18,
                    color: isSelected
                        ? context.campus.info.onContainer
                        : context.colors.onSurfaceVariant,
                  ),
            showCheckmark: false,
            selected: isSelected,
            labelStyle: context.textStyles.labelLarge?.copyWith(
              color: isSelected
                  ? context.campus.info.onContainer
                  : context.colors.onSurface,
            ),
            onSelected: (_) => onSelected(option.value),
          );
        },
      ),
    );
  }
}
