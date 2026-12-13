import 'package:flutter/material.dart';

/// One built-in food picture: an icon on a warm gradient "plate".
///
/// These are drawn by Flutter, so they need no image files, no internet and
/// no licence, and stay sharp at every size. Each menu item gets one, either
/// from its `imageKey` field or guessed from its name and type.
class FoodArtStyle {
  const FoodArtStyle({
    required this.key,
    required this.label,
    required this.icon,
    required this.from,
    required this.to,
    this.keywords = const [],
  });

  final String key;
  final String label;
  final IconData icon;

  /// Gradient colours for light mode. Dark mode uses deeper versions.
  final Color from;
  final Color to;

  /// Words in an item name that select this style (lower case).
  final List<String> keywords;
}

class FoodArt {
  FoodArt._();

  /// All styles, in the order shown in the admin picker. More specific
  /// keywords come first, so "Chicken Club Sandwich" is a sandwich, not
  /// chicken, and "Aloo Paratha with Chai" is a paratha.
  static const List<FoodArtStyle> styles = [
    FoodArtStyle(
      key: 'burger',
      label: 'Burger',
      icon: Icons.lunch_dining,
      from: Color(0xFFFFB74D),
      to: Color(0xFFE65100),
      keywords: ['burger', 'zinger', 'bun kabab', 'bun kebab'],
    ),
    FoodArtStyle(
      key: 'sandwich',
      label: 'Sandwich / toast',
      icon: Icons.breakfast_dining,
      from: Color(0xFFFFE082),
      to: Color(0xFFF9A825),
      keywords: ['sandwich', 'club', 'toast', 'bread'],
    ),
    FoodArtStyle(
      key: 'pizza',
      label: 'Pizza',
      icon: Icons.local_pizza,
      from: Color(0xFFFF8A65),
      to: Color(0xFFD84315),
      keywords: ['pizza'],
    ),
    FoodArtStyle(
      key: 'fries',
      label: 'Fries / nuggets',
      icon: Icons.fastfood,
      from: Color(0xFFFFD54F),
      to: Color(0xFFEF6C00),
      keywords: ['fries', 'nugget', 'chips', 'wings'],
    ),
    FoodArtStyle(
      key: 'roll',
      label: 'Roll / shawarma / kabab',
      icon: Icons.kebab_dining,
      from: Color(0xFFBCAAA4),
      to: Color(0xFF6D4C41),
      keywords: ['roll', 'shawarma', 'wrap', 'kabab', 'kebab', 'tikka'],
    ),
    FoodArtStyle(
      key: 'snack',
      label: 'Samosa / pakora / snack',
      icon: Icons.tapas,
      from: Color(0xFFFFCC80),
      to: Color(0xFFBF6A02),
      keywords: ['samosa', 'pakora', 'snack', 'spring roll'],
    ),
    FoodArtStyle(
      key: 'paratha',
      label: 'Paratha / puri / naan',
      icon: Icons.bakery_dining,
      from: Color(0xFFFFE0B2),
      to: Color(0xFFD08B2C),
      keywords: ['paratha', 'puri', 'naan', 'roti', 'halwa'],
    ),
    FoodArtStyle(
      key: 'rice',
      label: 'Biryani / pulao / rice',
      icon: Icons.rice_bowl,
      from: Color(0xFFFFD180),
      to: Color(0xFFE08A00),
      keywords: ['biryani', 'pulao', 'rice', 'chawal'],
    ),
    FoodArtStyle(
      key: 'curry',
      label: 'Karahi / nihari / curry',
      icon: Icons.soup_kitchen,
      from: Color(0xFFEF9A9A),
      to: Color(0xFFB71C1C),
      keywords: [
        'karahi',
        'nihari',
        'curry',
        'qorma',
        'korma',
        'daal',
        'dal',
        'haleem',
      ],
    ),
    FoodArtStyle(
      key: 'chaat',
      label: 'Chaat / dahi bhalla',
      icon: Icons.ramen_dining,
      from: Color(0xFFFFAB91),
      to: Color(0xFFC2185B),
      keywords: ['chaat', 'bhalla', 'gol gappa', 'salad'],
    ),
    FoodArtStyle(
      key: 'dessert',
      label: 'Dessert / ice cream',
      icon: Icons.icecream,
      from: Color(0xFFF8BBD0),
      to: Color(0xFFAD1457),
      keywords: ['ice cream', 'kulfi', 'dessert', 'kheer', 'cake', 'brownie'],
    ),
    FoodArtStyle(
      key: 'coffee',
      label: 'Coffee',
      icon: Icons.coffee,
      from: Color(0xFFD7CCC8),
      to: Color(0xFF5D4037),
      keywords: ['coffee', 'latte', 'cappuccino', 'espresso'],
    ),
    FoodArtStyle(
      key: 'chai',
      label: 'Chai / tea',
      icon: Icons.emoji_food_beverage,
      from: Color(0xFFFFCCBC),
      to: Color(0xFF8D4E2A),
      keywords: ['chai', 'tea', 'qahwa', 'kahwa'],
    ),
    FoodArtStyle(
      key: 'juice',
      label: 'Juice / lassi / shake',
      icon: Icons.blender,
      from: Color(0xFFFFE57F),
      to: Color(0xFFFF8F00),
      keywords: ['juice', 'lassi', 'shake', 'smoothie', 'sharbat', 'rooh afza'],
    ),
    FoodArtStyle(
      key: 'cold_drink',
      label: 'Cold drink / mocktail',
      icon: Icons.local_drink,
      from: Color(0xFF80DEEA),
      to: Color(0xFF00838F),
      keywords: [
        'margarita',
        'lime',
        'lemon',
        'soda',
        'soft drink',
        'cola',
        'mocktail',
      ],
    ),
    FoodArtStyle(
      key: 'water',
      label: 'Water',
      icon: Icons.water_drop,
      from: Color(0xFF90CAF9),
      to: Color(0xFF1565C0),
      keywords: ['water'],
    ),
    // Fallbacks by menu type, used when no keyword matches.
    FoodArtStyle(
      key: 'meal',
      label: 'Meal (general)',
      icon: Icons.dinner_dining,
      from: Color(0xFFFFCC80),
      to: Color(0xFFC62828),
    ),
    FoodArtStyle(
      key: 'drink',
      label: 'Drink (general)',
      icon: Icons.local_cafe,
      from: Color(0xFFB2EBF2),
      to: Color(0xFF00695C),
    ),
  ];

  static FoodArtStyle? byKey(String? key) {
    if (key == null) return null;
    for (final s in styles) {
      if (s.key == key) return s;
    }
    return null;
  }

  /// The picture for an item: its saved [imageKey] if valid, else the first
  /// style whose keyword is in [name], else a general one for its [type].
  static FoodArtStyle resolve({
    required String name,
    required String type,
    String? imageKey,
  }) {
    final saved = byKey(imageKey);
    if (saved != null) return saved;
    final lower = name.toLowerCase();
    for (final s in styles) {
      for (final k in s.keywords) {
        if (lower.contains(k)) return s;
      }
    }
    return byKey(type == 'beverage' ? 'drink' : 'meal')!;
  }
}

/// Draws a [FoodArtStyle] to fill its box. Works as a small square
/// thumbnail and as a wide banner, in light and dark mode.
class FoodArtView extends StatelessWidget {
  const FoodArtView({super.key, required this.style});

  final FoodArtStyle style;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Dark mode: deeper, less glowing colours so the card does not shine.
    final from = dark
        ? Color.lerp(style.from, Colors.black, 0.45)!
        : style.from;
    final to = dark ? Color.lerp(style.to, Colors.black, 0.35)! : style.to;
    return Semantics(
      label: '${style.label} picture',
      image: true,
      child: LayoutBuilder(
        builder: (context, box) {
          final side = box.biggest.shortestSide.isFinite
              ? box.biggest.shortestSide
              : 96.0;
          return DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [from, to],
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Soft decorative bubbles.
                Positioned(
                  right: -side * 0.18,
                  top: -side * 0.18,
                  child: _bubble(side * 0.6, 0.16),
                ),
                Positioned(
                  left: -side * 0.12,
                  bottom: -side * 0.16,
                  child: _bubble(side * 0.45, 0.12),
                ),
                // The "plate".
                Container(
                  width: side * 0.66,
                  height: side * 0.66,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: dark ? 0.12 : 0.28),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: dark ? 0.18 : 0.45),
                      width: side * 0.02,
                    ),
                  ),
                ),
                Icon(
                  style.icon,
                  size: side * 0.4,
                  color: Colors.white,
                  shadows: [
                    Shadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: side * 0.06,
                      offset: Offset(0, side * 0.02),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _bubble(double size, double alpha) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: alpha),
    ),
  );
}
