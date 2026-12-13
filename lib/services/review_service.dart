import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/cafe_location.dart';
import '../models/review.dart';

/// Reads and writes cafe reviews in the `reviews` collection.
///
/// Queries use a single `where` and sort in the app, so no Firestore index
/// is needed. When Firebase is unavailable the streams emit empty data.
class ReviewService {
  CollectionReference<Map<String, dynamic>>? get _reviews {
    try {
      return FirebaseFirestore.instance.collection('reviews');
    } catch (error) {
      debugPrint('ReviewService: Firebase unavailable ($error)');
      return null;
    }
  }

  List<Review> _parse(QuerySnapshot<Map<String, dynamic>> snapshot) {
    final reviews = <Review>[];
    for (final doc in snapshot.docs) {
      try {
        reviews.add(Review.fromMap(doc.id, doc.data()));
      } on FormatException catch (e) {
        debugPrint('ReviewService: skipped ${doc.id}: ${e.message}');
      }
    }
    reviews.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return reviews;
  }

  /// All reviews for one cafe, newest first.
  Stream<List<Review>> watchCafe(CafeLocation cafe) {
    final reviews = _reviews;
    if (reviews == null) return Stream.value(const []);
    return reviews.where('cafe', isEqualTo: cafe.key).snapshots().map(_parse);
  }

  Stream<ReviewSummary> watchSummary(CafeLocation cafe) =>
      watchCafe(cafe).map(ReviewSummary.of);

  /// The reviews this student has written (to know which orders are rated).
  Stream<List<Review>> watchMine(String uid) {
    final reviews = _reviews;
    if (reviews == null) return Stream.value(const []);
    return reviews.where('studentUid', isEqualTo: uid).snapshots().map(_parse);
  }

  /// Saves a review for [orderGroupId]. Fails if one already exists.
  Future<void> submit({
    required CafeLocation cafe,
    required String orderGroupId,
    required String studentUid,
    required String studentName,
    required int stars,
    required String comment,
  }) async {
    if (stars < 1 || stars > 5) throw ArgumentError('Choose 1 to 5 stars.');
    final reviews = _reviews;
    if (reviews == null) throw StateError('Reviews are unavailable offline.');
    await reviews.doc(orderGroupId).set({
      'cafe': cafe.key,
      'orderGroupId': orderGroupId,
      'studentUid': studentUid,
      'studentName': studentName,
      'stars': stars,
      'comment': comment.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
