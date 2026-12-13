import 'package:cloud_firestore/cloud_firestore.dart';

import 'cafe_location.dart';

/// A student's star rating and comment for one collected order.
class Review {
  const Review({
    required this.id,
    required this.cafe,
    required this.studentUid,
    required this.studentName,
    required this.stars,
    required this.comment,
    required this.createdAt,
  });

  static const maxCommentLength = 500;

  factory Review.fromMap(String id, Map<String, dynamic> data) {
    final cafe = CafeLocationInfo.fromKey(data['cafe']);
    final stars = data['stars'];
    final created = data['createdAt'];
    if (cafe == null ||
        stars is! int ||
        stars < 1 ||
        stars > 5 ||
        data['studentUid'] is! String ||
        created is! Timestamp) {
      throw FormatException('Review $id has invalid fields.');
    }
    return Review(
      id: id,
      cafe: cafe,
      studentUid: data['studentUid'] as String,
      studentName: data['studentName'] is String
          ? data['studentName'] as String
          : 'Student',
      stars: stars,
      comment: data['comment'] is String ? data['comment'] as String : '',
      createdAt: created.toDate(),
    );
  }

  /// The review id is the order group id, so each order is reviewed once.
  final String id;
  final CafeLocation cafe;
  final String studentUid;
  final String studentName;
  final int stars;
  final String comment;
  final DateTime createdAt;
}

/// Average rating and review count for a cafe.
class ReviewSummary {
  const ReviewSummary({required this.average, required this.count});

  static const empty = ReviewSummary(average: 0, count: 0);

  factory ReviewSummary.of(Iterable<Review> reviews) {
    final list = reviews.toList();
    if (list.isEmpty) return empty;
    final total = list.fold<int>(0, (total, r) => total + r.stars);
    return ReviewSummary(average: total / list.length, count: list.length);
  }

  final double average;
  final int count;

  bool get hasReviews => count > 0;

  /// "4.3 (58)" or "No reviews yet".
  String get label =>
      hasReviews ? '${average.toStringAsFixed(1)} ($count)' : 'No reviews yet';
}
