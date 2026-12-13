import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/menu_item.dart';
import '../../theme/app_theme.dart';
import 'food_art.dart';

/// The real food photos bundled under assets/food/, read once from the
/// app's asset list. Empty until loaded, and empty when no photos were added.
class FoodPhotos {
  FoodPhotos._();

  static final ValueNotifier<Set<String>> available = () {
    final notifier = ValueNotifier<Set<String>>(const {});
    AssetManifest.loadFromAssetBundle(rootBundle)
        .then((manifest) {
          notifier.value = manifest
              .listAssets()
              .where((a) => a.startsWith('assets/food/') && a.endsWith('.jpg'))
              .toSet();
        })
        .catchError((Object _) {});
    return notifier;
  }();
}

/// The picture of a canteen menu item.
///
/// * If an admin or cafe manager saved a photo link (`imageUrl`), the photo
///   is loaded from the internet. While it loads, and if it fails (no
///   internet, broken link), the built-in food picture is shown instead, so
///   the card never shows an empty box or an error icon.
/// * Otherwise the built-in picture from [FoodArt] is shown (works offline).
class MenuItemImage extends StatelessWidget {
  const MenuItemImage({
    super.key,
    required this.item,
    this.size = 84,
    this.borderRadius,
    this.dimmed = false,
  });

  final CanteenMenuItem item;

  /// Width and height of the square. Ignored when [size] is null, then the
  /// picture fills its parent (for wide banners).
  final double? size;
  final BorderRadius? borderRadius;

  /// Greyed out (sold-out items).
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final style = FoodArt.resolve(
      name: item.name,
      type: item.type,
      imageKey: item.imageKey,
    );
    // Built-in picture: the drawn visual, with a real photo from
    // assets/food/<key>.jpg faded in on top only when that file is really
    // bundled. Checking the asset list first avoids "404" errors on web for
    // photos that were never added.
    final photoPath = 'assets/food/${style.key}.jpg';
    final art = ValueListenableBuilder<Set<String>>(
      valueListenable: FoodPhotos.available,
      builder: (context, photos, _) => Stack(
        fit: StackFit.expand,
        children: [
          FoodArtView(style: style),
          if (photos.contains(photoPath))
            Image.asset(
              photoPath,
              fit: BoxFit.cover,
              cacheWidth: size == null
                  ? null
                  : (size! * MediaQuery.devicePixelRatioOf(context)).round(),
              semanticLabel: item.name,
              frameBuilder: (context, child, frame, sync) => AnimatedOpacity(
                opacity: frame == null ? 0 : 1,
                duration: const Duration(milliseconds: 200),
                child: child,
              ),
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
        ],
      ),
    );
    final url = item.imageUrl;
    Widget picture = art;
    if (url != null) {
      final dpr = MediaQuery.devicePixelRatioOf(context);
      picture = Image.network(
        url,
        fit: BoxFit.cover,
        cacheWidth: size == null ? null : (size! * dpr).round(),
        semanticLabel: item.name,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Stack(
            fit: StackFit.expand,
            children: [
              art,
              const Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          );
        },
        errorBuilder: (_, _, _) => art,
      );
    }
    if (dimmed) {
      picture = ColorFiltered(
        colorFilter: const ColorFilter.matrix([
          0.33, 0.33, 0.33, 0, 0, //
          0.33, 0.33, 0.33, 0, 0, //
          0.33, 0.33, 0.33, 0, 0, //
          0, 0, 0, 1, 0, //
        ]),
        child: picture,
      );
    }
    final clipped = ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.circular(AppRadius.md),
      child: picture,
    );
    return size == null
        ? clipped
        : SizedBox.square(dimension: size, child: clipped);
  }
}
