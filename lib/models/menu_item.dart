import 'package:cloud_firestore/cloud_firestore.dart';

class CanteenMenuItem {
  const CanteenMenuItem({
    required this.id,
    required this.name,
    required this.price,
    required this.preparationMinutes,
    required this.type,
    this.isAvailable = true,
    this.imageKey,
    this.imageUrl,
  });

  factory CanteenMenuItem.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    final name = data['name'];
    final price = data['price'];
    final preparationMinutes = data['preparationMinutes'];
    final type = data['type'];
    if (name is! String ||
        price is! num ||
        !price.toDouble().isFinite ||
        price < 0 ||
        preparationMinutes is! int ||
        preparationMinutes <= 0 ||
        type is! String ||
        !types.contains(type)) {
      throw FormatException('Menu item ${document.id} has invalid fields.');
    }
    return CanteenMenuItem(
      id: document.id,
      name: name,
      price: price.toDouble(),
      preparationMinutes: preparationMinutes,
      type: type,
      isAvailable: data['isAvailable'] != false,
      imageKey: _text(data['imageKey']),
      imageUrl: _httpsUrl(data['imageUrl']),
    );
  }

  static const types = ['fast food', 'desi', 'beverage'];

  final String id;
  final String name;
  final double price;
  final int preparationMinutes;
  final String type;

  /// False when the cafe marked the item sold out for today.
  final bool isAvailable;

  /// Which built-in food picture to show (for example 'burger', 'chai').
  /// Null means "pick one from the name and type" (see FoodArt).
  final String? imageKey;

  /// Optional photo link set by an admin or cafe manager. Shown instead of
  /// the built-in picture; if it fails to load the built-in one is shown.
  final String? imageUrl;

  static const maxImageUrlLength = 500;

  static String? _text(Object? v) => v is String && v.isNotEmpty ? v : null;

  /// Only https links are used, so a typo never shows a broken picture.
  static String? _httpsUrl(Object? v) {
    if (v is! String || v.length > maxImageUrlLength) return null;
    return isValidImageUrl(v) ? v : null;
  }

  static bool isValidImageUrl(String url) {
    final uri = Uri.tryParse(url.trim());
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
  }
}
