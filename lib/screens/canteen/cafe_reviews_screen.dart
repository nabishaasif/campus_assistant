import 'package:flutter/material.dart';

import '../../models/cafe_location.dart';
import '../../models/review.dart';
import '../../services/review_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/canteen/rating_stars.dart';
import '../../widgets/common/common.dart';

/// Average rating and every review for one cafe.
class CafeReviewsScreen extends StatelessWidget {
  const CafeReviewsScreen({
    super.key,
    required this.cafe,
    this.service,
    this.source,
  });

  final CafeLocation cafe;
  final ReviewService? service;

  /// Replaces the live data; used by tests.
  final Stream<List<Review>>? source;

  @override
  Widget build(BuildContext context) {
    final stream = source ?? (service ?? ReviewService()).watchCafe(cafe);
    return Scaffold(
      appBar: AppBar(title: Text('${cafe.displayName} reviews')),
      body: StreamBuilder<List<Review>>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) return ErrorState(error: snapshot.error);
          if (!snapshot.hasData) return const LoadingSkeleton();
          final reviews = snapshot.data!;
          final summary = ReviewSummary.of(reviews);
          if (reviews.isEmpty) {
            return const EmptyState(
              icon: Icons.rate_review_outlined,
              title: 'No reviews yet',
              message:
                  'Order from this cafe, then rate it from My Orders once you '
                  'have collected your food.',
            );
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.margin),
            children: [
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      Text(
                        summary.average.toStringAsFixed(1),
                        style: context.textStyles.displaySmall,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RatingStars(value: summary.average, size: 22),
                          Text(
                            '${summary.count} review'
                            '${summary.count == 1 ? '' : 's'}',
                            style: context.textStyles.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final r in reviews)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                r.studentName,
                                style: context.textStyles.titleSmall,
                              ),
                            ),
                            Text(
                              timeAgo(r.createdAt),
                              style: context.textStyles.bodySmall,
                            ),
                          ],
                        ),
                        RatingStars(value: r.stars.toDouble(), size: 16),
                        if (r.comment.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(r.comment),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
