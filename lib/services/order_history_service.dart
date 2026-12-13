import 'dart:async';

import 'package:flutter/foundation.dart';

import 'canteen_service.dart';

/// A student's orders from all three cafes in one list, newest first.
class OrderHistoryService {
  /// [source] replaces the live data; used by tests.
  OrderHistoryService({Stream<List<CafeReceipt>>? source}) : _source = source;

  final Stream<List<CafeReceipt>>? _source;

  Stream<List<CafeReceipt>> watch(String? uid) {
    if (_source != null) return _source;
    if (uid == null) return Stream.value(const []);

    late final StreamController<List<CafeReceipt>> controller;
    final subscriptions = <StreamSubscription<dynamic>>[];
    controller = StreamController<List<CafeReceipt>>(
      onListen: () {
        final latest = <CafeLocation, List<CafeReceipt>>{};
        for (final cafe in CafeLocation.values) {
          try {
            subscriptions.add(
              CanteenService(cafe: cafe).watchReceipts(uid).listen((list) {
                latest[cafe] = list;
                if (latest.length < CafeLocation.values.length) return;
                controller.add(mergeReceipts(latest.values));
              }, onError: controller.addError),
            );
          } catch (error) {
            debugPrint('OrderHistoryService: unavailable ($error)');
            latest[cafe] = const [];
          }
        }
      },
      onCancel: () async {
        for (final s in subscriptions) {
          await s.cancel();
        }
      },
    );
    return controller.stream;
  }
}

/// Joins lists of receipts and sorts them newest first.
List<CafeReceipt> mergeReceipts(Iterable<List<CafeReceipt>> lists) {
  final all = [for (final l in lists) ...l];
  all.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return all;
}
