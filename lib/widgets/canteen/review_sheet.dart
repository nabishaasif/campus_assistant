import 'package:flutter/material.dart';

import '../../models/review.dart';
import '../../theme/app_theme.dart';
import 'rating_stars.dart';

/// What the student entered in the review form.
class ReviewDraft {
  const ReviewDraft({required this.stars, required this.comment});

  final int stars;
  final String comment;
}

/// Bottom sheet to rate an order. Returns null when dismissed.
Future<ReviewDraft?> showReviewSheet(
  BuildContext context, {
  required String cafeName,
}) {
  return showModalBottomSheet<ReviewDraft>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ReviewForm(cafeName: cafeName),
  );
}

class _ReviewForm extends StatefulWidget {
  const _ReviewForm({required this.cafeName});

  final String cafeName;

  @override
  State<_ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<_ReviewForm> {
  final _comment = TextEditingController();
  int _stars = 0;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.margin,
        0,
        AppSpacing.margin,
        AppSpacing.margin + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rate your order from ${widget.cafeName}',
              style: context.textStyles.titleLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            Center(
              child: RatingInput(
                value: _stars,
                onChanged: (v) => setState(() => _stars = v),
              ),
            ),
            TextField(
              controller: _comment,
              maxLength: Review.maxCommentLength,
              maxLines: 3,
              minLines: 2,
              decoration: const InputDecoration(
                labelText: 'Comment (optional)',
                hintText: 'How was the food and the service?',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _stars == 0
                    ? null
                    : () => Navigator.pop(
                        context,
                        ReviewDraft(
                          stars: _stars,
                          comment: _comment.text.trim(),
                        ),
                      ),
                child: const Text('Submit review'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
