import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/cafe_location.dart';
import '../models/cafe_order.dart';
import '../models/cart_line.dart';
import '../models/menu_item.dart';
import '../models/order_status.dart';

// These used to be defined in this file. Re-exported so existing imports of
// canteen_service.dart keep working.
export '../models/cafe_location.dart';
export '../models/cafe_order.dart';
export '../models/cart_line.dart';
export '../models/menu_item.dart';
export '../models/order_status.dart';
export '../utils/formatters.dart';

class CanteenService {
  CanteenService({
    this.cafe = CafeLocation.newCafe,
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Maximum quantity of a single menu item in one order.
  static const maxQuantityPerItem = 20;

  /// Keeps each atomic order batch within Firestore's security-rule access cap.
  static const maxDistinctItemsPerOrder = 10;

  final CafeLocation cafe;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _menu =>
      _firestore.collection(switch (cafe) {
        CafeLocation.newCafe => 'menu_items',
        CafeLocation.oldCafe => 'old_cafe_menu_items',
        CafeLocation.desiCafe => 'desi_cafe_menu_items',
      });
  CollectionReference<Map<String, dynamic>> get _orders =>
      _firestore.collection(switch (cafe) {
        CafeLocation.newCafe => 'orders',
        CafeLocation.oldCafe => 'old_cafe_orders',
        CafeLocation.desiCafe => 'desi_cafe_orders',
      });
  CollectionReference<Map<String, dynamic>> get _complaints =>
      _firestore.collection(switch (cafe) {
        CafeLocation.newCafe => 'canteen_complaints',
        CafeLocation.oldCafe => 'old_cafe_complaints',
        CafeLocation.desiCafe => 'desi_cafe_complaints',
      });
  CollectionReference<Map<String, dynamic>> get _profiles =>
      _firestore.collection('users');

  Stream<List<CanteenMenuItem>> watchMenu() {
    return _menu
        .orderBy('name')
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map(CanteenMenuItem.fromDocument).toList(),
        );
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchOrders() {
    return _orders.snapshots();
  }

  /// Moves every line of an order to [status] (placed, preparing, ready,
  /// collected). Kept in the database so students can see their history.
  Future<void> advanceOrder(
    List<String> documentIds,
    OrderStatus status,
  ) async {
    if (documentIds.isEmpty || documentIds.length > 500) {
      throw ArgumentError('The order has an invalid number of item records.');
    }
    final batch = _firestore.batch();
    for (final documentId in documentIds) {
      batch.update(_orders.doc(documentId), {
        'status': status.name,
        'statusUpdatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  /// Marks the order as collected (it stays in the student's history).
  Future<void> completeOrder(List<String> documentIds) =>
      advanceOrder(documentIds, OrderStatus.collected);

  /// Marks a menu item sold out (false) or available again (true).
  Future<void> setAvailability(String itemId, bool isAvailable) =>
      _menu.doc(itemId).update({'isAvailable': isAvailable});

  Future<void> addMenuItem({
    required String name,
    required double price,
    required int preparationMinutes,
    required String type,
    String? imageKey,
    String? imageUrl,
  }) async {
    final normalizedType = type.trim().toLowerCase();
    if (name.trim().isEmpty ||
        !price.isFinite ||
        price < 0 ||
        preparationMinutes < 1 ||
        preparationMinutes > 1440 ||
        !CanteenMenuItem.types.contains(normalizedType)) {
      throw ArgumentError('Enter valid menu item details.');
    }
    await _menu.add({
      'name': name.trim(),
      'price': price,
      'preparationMinutes': preparationMinutes,
      'type': normalizedType,
      ...imageFields(imageKey: imageKey, imageUrl: imageUrl, forUpdate: false),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Changes the picture of a menu item. Pass null for [imageKey] to let the
  /// app pick a picture from the name, and null for [imageUrl] to remove a
  /// photo link.
  Future<void> setMenuImage(
    String itemId, {
    String? imageKey,
    String? imageUrl,
  }) {
    return _menu
        .doc(itemId)
        .update(
          imageFields(imageKey: imageKey, imageUrl: imageUrl, forUpdate: true),
        );
  }

  /// The Firestore fields for a menu picture. Empty values are left out on
  /// create and deleted on update. Throws [ArgumentError] for a link that
  /// is not https.
  static Map<String, Object> imageFields({
    String? imageKey,
    String? imageUrl,
    required bool forUpdate,
  }) {
    final key = imageKey?.trim() ?? '';
    final url = imageUrl?.trim() ?? '';
    if (url.isNotEmpty &&
        (url.length > CanteenMenuItem.maxImageUrlLength ||
            !CanteenMenuItem.isValidImageUrl(url))) {
      throw ArgumentError('The photo link must start with https://');
    }
    return {
      if (key.isNotEmpty)
        'imageKey': key
      else if (forUpdate)
        'imageKey': FieldValue.delete(),
      if (url.isNotEmpty)
        'imageUrl': url
      else if (forUpdate)
        'imageUrl': FieldValue.delete(),
    };
  }

  Future<void> removeMenuItem(String itemId) async {
    await _menu.doc(itemId).delete();
  }

  Future<void> submitComplaint({
    required String uid,
    required String complaint,
  }) async {
    final text = complaint.trim();
    if (text.isEmpty) throw ArgumentError('Enter your complaint.');
    final profile = await _getStudentProfile(uid);
    await _complaints.add({
      'studentUid': uid,
      'studentId': profile['studentId'],
      'complaint': text,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<int> placeOrder({
    required String uid,
    required CanteenMenuItem item,
    required String customerName,
    required String note,
  }) async {
    final receipt = await placeCartOrder(
      uid: uid,
      lines: [CartLine(item: item, quantity: 1)],
      customerName: customerName,
      note: note,
    );
    return receipt.preparationMinutes;
  }

  /// Places a whole cart as one order and returns the token/bill.
  ///
  /// Writes one document per cart line to this cafe's orders collection, using
  /// the same fields as [placeOrder] plus `quantity`, `token` and
  /// `orderGroupId`. All lines are written in a single batch, so either the
  /// whole order is saved or none of it is. Name, price and preparation time
  /// are re-read from the menu so the student cannot be charged a stale price.
  Future<CafeReceipt> placeCartOrder({
    required String uid,
    required List<CartLine> lines,
    required String customerName,
    required String note,
  }) async {
    final normalizedName = customerName.trim();
    if (normalizedName.isEmpty) {
      throw ArgumentError('Enter the name for this order.');
    }
    if (lines.isEmpty) throw ArgumentError('Your cart is empty.');
    if (lines.length > maxDistinctItemsPerOrder) {
      throw ArgumentError(
        'An order can contain at most $maxDistinctItemsPerOrder different items.',
      );
    }
    for (final line in lines) {
      if (line.quantity < 1 || line.quantity > maxQuantityPerItem) {
        throw ArgumentError('Invalid quantity for ${line.item.name}.');
      }
    }

    final profile = await _getStudentProfile(uid);
    final snapshots = await Future.wait(
      lines.map((line) => _menu.doc(line.item.id).get()),
    );

    final groupId = _orders.doc().id;
    final token = groupId.substring(0, 5).toUpperCase();
    final now = DateTime.now();
    final trimmedNote = note.trim();
    final batch = _firestore.batch();
    final receiptLines = <CafeReceiptLine>[];
    var total = 0.0;
    var longestPreparation = 0;

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final snapshot = snapshots[i];
      if (!snapshot.exists) {
        throw StateError('${line.item.name} is no longer available.');
      }
      final data = snapshot.data()!;
      final preparationMinutes = data['preparationMinutes'];
      final currentName = data['name'];
      final currentPrice = data['price'];
      if (data['isAvailable'] == false) {
        throw StateError('${line.item.name} is sold out right now.');
      }
      if (preparationMinutes is! int ||
          preparationMinutes < 1 ||
          preparationMinutes > 1440) {
        throw FormatException('The menu item has an invalid preparation time.');
      }
      if (currentName is! String) {
        throw FormatException('The menu item has an invalid name.');
      }
      if (currentPrice is! num ||
          !currentPrice.toDouble().isFinite ||
          currentPrice < 0) {
        throw FormatException('The menu item has an invalid price.');
      }

      batch.set(_orders.doc(), {
        'menuItemId': line.item.id,
        'itemName': currentName,
        'price': currentPrice,
        'quantity': line.quantity,
        'token': token,
        'orderGroupId': groupId,
        'studentUid': uid,
        'studentId': profile['studentId'],
        'customerName': normalizedName,
        'note': trimmedNote,
        'preparationMinutes': preparationMinutes,
        'status': OrderStatus.placed.name,
        'statusUpdatedAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(
          now.add(Duration(minutes: preparationMinutes)),
        ),
      });

      receiptLines.add(
        CafeReceiptLine(
          name: currentName,
          quantity: line.quantity,
          unitPrice: currentPrice.toDouble(),
        ),
      );
      total += currentPrice.toDouble() * line.quantity;
      if (preparationMinutes > longestPreparation) {
        longestPreparation = preparationMinutes;
      }
    }

    await batch.commit();

    return CafeReceipt(
      token: token,
      customerName: normalizedName,
      note: trimmedNote,
      lines: receiptLines,
      total: total,
      preparationMinutes: longestPreparation,
      createdAt: now,
      orderGroupId: groupId,
      cafe: cafe,
    );
  }

  /// Loads this student's saved orders and groups their item documents into
  /// the receipts shown by the token button.
  Future<List<CafeReceipt>> loadReceipts(String uid) async {
    final snapshot = await _orders.where('studentUid', isEqualTo: uid).get();
    return _receiptsFromDocuments(snapshot.docs);
  }

  /// Watches the student's saved receipts so completing an order removes its
  /// bill from the student view immediately.
  Stream<List<CafeReceipt>> watchReceipts(String uid) {
    return _orders
        .where('studentUid', isEqualTo: uid)
        .snapshots()
        .map((snapshot) => _receiptsFromDocuments(snapshot.docs));
  }

  List<CafeReceipt> _receiptsFromDocuments(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
  ) {
    final grouped =
        <String, List<QueryDocumentSnapshot<Map<String, dynamic>>>>{};

    for (final document in documents) {
      final data = document.data();
      final groupId = data['orderGroupId'];
      if (groupId != null && (groupId is! String || groupId.isEmpty)) {
        throw FormatException('Order ${document.id} has an invalid group ID.');
      }
      final key = groupId is String ? groupId : document.id;
      grouped.putIfAbsent(key, () => []).add(document);
    }

    final receipts = grouped.entries.map((entry) {
      final documents = entry.value;
      final first = documents.first.data();
      final customerName = first['customerName'];
      final note = first['note'];
      final createdAt = first['createdAt'];
      final token = first['token'];
      if (customerName is! String ||
          note is! String ||
          createdAt is! Timestamp ||
          (token != null && (token is! String || token.isEmpty))) {
        throw FormatException(
          'Order ${documents.first.id} has invalid fields.',
        );
      }

      final lines = <CafeReceiptLine>[];
      var total = 0.0;
      var longestPreparation = 0;
      for (final document in documents) {
        final data = document.data();
        final name = data['itemName'];
        final price = data['price'];
        final quantity = data['quantity'] ?? 1;
        final preparationMinutes = data['preparationMinutes'];
        if (name is! String ||
            price is! num ||
            !price.toDouble().isFinite ||
            price < 0 ||
            quantity is! int ||
            quantity < 1 ||
            preparationMinutes is! int ||
            preparationMinutes < 1 ||
            data['customerName'] != customerName ||
            data['note'] != note ||
            data['createdAt'] != createdAt ||
            data['token'] != token) {
          throw FormatException('Order ${document.id} has invalid fields.');
        }

        lines.add(
          CafeReceiptLine(
            name: name,
            quantity: quantity,
            unitPrice: price.toDouble(),
          ),
        );
        total += price.toDouble() * quantity;
        if (preparationMinutes > longestPreparation) {
          longestPreparation = preparationMinutes;
        }
      }

      var status = OrderStatus.collected;
      for (final document in documents) {
        final lineStatus = OrderStatus.fromName(document.data()['status']);
        if (lineStatus.index < status.index) status = lineStatus;
      }

      final legacyToken = entry.key
          .substring(0, entry.key.length < 5 ? entry.key.length : 5)
          .toUpperCase();
      return CafeReceipt(
        token: token is String ? token : legacyToken,
        customerName: customerName,
        note: note,
        lines: lines,
        total: total,
        preparationMinutes: longestPreparation,
        createdAt: createdAt.toDate(),
        orderGroupId: entry.key,
        status: status,
        cafe: cafe,
      );
    }).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return receipts;
  }

  Future<Map<String, dynamic>> _getStudentProfile(String uid) async {
    final snapshot = await _profiles.doc(uid).get();
    final profile = snapshot.data();
    final studentId = profile?['studentId'];
    if (!snapshot.exists ||
        profile?['role'] != 'student' ||
        studentId is! String ||
        studentId.trim().isEmpty) {
      throw StateError('A valid student profile is required for this action.');
    }
    return profile!;
  }
}
