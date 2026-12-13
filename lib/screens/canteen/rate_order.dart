import 'package:flutter/material.dart';

import '../../models/cafe_location.dart';
import '../../models/cafe_order.dart';
import '../../services/review_service.dart';
import '../../services/student_profile_service.dart';
import '../../widgets/canteen/review_sheet.dart';

/// Opens the rating sheet for a collected order and saves the review.
/// Shows a message when done or when something goes wrong.
Future<void> rateOrder(
  BuildContext context, {
  required CafeReceipt receipt,
  required StudentProfile? profile,
  ReviewService? service,
}) async {
  final cafe = receipt.cafe;
  final messenger = ScaffoldMessenger.of(context);
  if (profile == null || cafe == null || receipt.orderGroupId.isEmpty) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Sign in to rate your order.')),
    );
    return;
  }
  final draft = await showReviewSheet(context, cafeName: cafe.displayName);
  if (draft == null) return;
  try {
    await (service ?? ReviewService()).submit(
      cafe: cafe,
      orderGroupId: receipt.orderGroupId,
      studentUid: profile.uid,
      studentName: profile.name,
      stars: draft.stars,
      comment: draft.comment,
    );
    messenger.showSnackBar(
      const SnackBar(content: Text('Thanks for your review!')),
    );
  } catch (error) {
    messenger.showSnackBar(
      SnackBar(content: Text('Could not save your review: $error')),
    );
  }
}
