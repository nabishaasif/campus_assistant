import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Grey placeholder blocks that gently pulse while data loads. Shaped like
/// the real content, so the screen does not jump when the data arrives.
class LoadingSkeleton extends StatefulWidget {
  const LoadingSkeleton({
    super.key,
    this.itemCount = 4,
    this.itemHeight = 72,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
    this.shrinkWrap = false,
  });

  final int itemCount;
  final double itemHeight;
  final EdgeInsetsGeometry padding;

  /// Use inside another scrolling list (for example a section of a page).
  final bool shrinkWrap;

  @override
  State<LoadingSkeleton> createState() => _LoadingSkeletonState();
}

class _LoadingSkeletonState extends State<LoadingSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final list = ListView.builder(
      shrinkWrap: widget.shrinkWrap,
      physics: widget.shrinkWrap
          ? const NeverScrollableScrollPhysics()
          : const AlwaysScrollableScrollPhysics(),
      padding: widget.padding,
      itemCount: widget.itemCount,
      itemBuilder: (context, _) => _SkeletonCard(height: widget.itemHeight),
    );

    return Semantics(
      label: 'Loading',
      child: FadeTransition(
        opacity: Tween<double>(begin: 0.45, end: 1).animate(_pulse),
        child: list,
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    final block = context.colors.surfaceContainerHighest;
    return Container(
      height: height,
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs + 2),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.campus.card,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: context.campus.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: height - AppSpacing.xl,
            height: height - AppSpacing.xl,
            decoration: BoxDecoration(
              color: block,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FractionallySizedBox(widthFactor: 0.6, child: _bar(block, 14)),
                const SizedBox(height: AppSpacing.sm),
                FractionallySizedBox(widthFactor: 0.9, child: _bar(block, 10)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bar(Color color, double height) => Container(
    height: height,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(AppRadius.sm),
    ),
  );
}
