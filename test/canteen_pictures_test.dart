import 'package:campus_assistant/data/seed_data.dart';
import 'package:campus_assistant/services/canteen_service.dart';
import 'package:campus_assistant/theme/app_theme.dart';
import 'package:campus_assistant/widgets/canteen/food_art.dart';
import 'package:campus_assistant/widgets/canteen/menu_item_image.dart';
import 'package:campus_assistant/widgets/canteen/menu_picture_editor.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

CanteenMenuItem _item(
  String name,
  String type, {
  String? imageKey,
  String? imageUrl,
}) => CanteenMenuItem(
  id: name,
  name: name,
  price: 100,
  preparationMinutes: 5,
  type: type,
  imageKey: imageKey,
  imageUrl: imageUrl,
);

void main() {
  test('food picture keys are unique', () {
    final keys = FoodArt.styles.map((s) => s.key).toList();
    expect(keys.toSet().length, keys.length);
  });

  test('pictures are guessed from the item name', () {
    String key(String name, [String type = 'fast food']) =>
        FoodArt.resolve(name: name, type: type).key;
    expect(key('Zinger Burger'), 'burger');
    expect(key('Chicken Club Sandwich'), 'sandwich');
    expect(key('Chicken Biryani', 'desi'), 'rice');
    expect(key('Doodh Patti Chai', 'beverage'), 'chai');
    expect(key('Cold Coffee', 'beverage'), 'coffee');
    expect(key('Mineral Water', 'beverage'), 'water');
    expect(key('Mystery Dish', 'desi'), 'meal');
    expect(key('Mystery Drink', 'beverage'), 'drink');
    // A saved key wins over the guess; an unknown saved key is ignored.
    expect(
      FoodArt.resolve(
        name: 'Zinger Burger',
        type: 'fast food',
        imageKey: 'pizza',
      ).key,
      'pizza',
    );
    expect(
      FoodArt.resolve(
        name: 'Zinger Burger',
        type: 'fast food',
        imageKey: 'nope',
      ).key,
      'burger',
    );
  });

  test('every sample menu item gets a real picture (not the general one)', () {
    for (final items in kSeedMenus.values) {
      for (final item in items) {
        if (item.imageKey != null) {
          expect(FoodArt.byKey(item.imageKey), isNotNull, reason: item.id);
        }
        final style = FoodArt.resolve(
          name: item.name,
          type: item.type,
          imageKey: item.imageKey,
        );
        expect(['meal', 'drink'], isNot(contains(style.key)), reason: item.id);
        expect(style.key.length, lessThanOrEqualTo(40));
      }
    }
  });

  test('menu items read picture fields and ignore non-https links', () {
    expect(CanteenMenuItem.isValidImageUrl('https://x.com/a.jpg'), isTrue);
    expect(CanteenMenuItem.isValidImageUrl('http://x.com/a.jpg'), isFalse);
    expect(CanteenMenuItem.isValidImageUrl('not a link'), isFalse);
  });

  test('picture fields for Firestore', () {
    expect(CanteenService.imageFields(forUpdate: false), isEmpty);
    expect(
      CanteenService.imageFields(
        imageKey: 'chai',
        imageUrl: ' https://x.com/a.jpg ',
        forUpdate: false,
      ),
      {'imageKey': 'chai', 'imageUrl': 'https://x.com/a.jpg'},
    );
    final update = CanteenService.imageFields(forUpdate: true);
    expect(update['imageKey'], isA<FieldValue>());
    expect(update['imageUrl'], isA<FieldValue>());
    expect(
      () => CanteenService.imageFields(imageUrl: 'ftp://x', forUpdate: false),
      throwsArgumentError,
    );
  });

  test('photo link validator', () {
    expect(MenuPictureFields.validateUrl(''), isNull);
    expect(MenuPictureFields.validateUrl('https://x.com/a.png'), isNull);
    expect(MenuPictureFields.validateUrl('x.com/a.png'), isNotNull);
  });

  for (final dark in [false, true]) {
    testWidgets('menu pictures render, and a broken link falls back '
        '(${dark ? 'dark' : 'light'})', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
          home: Scaffold(
            body: Column(
              children: [
                MenuItemImage(item: _item('Zinger Burger', 'fast food')),
                MenuItemImage(
                  item: _item('Green Tea', 'beverage'),
                  dimmed: true,
                ),
                MenuItemImage(
                  item: _item(
                    'Pizza Slice',
                    'fast food',
                    imageUrl: 'https://example.invalid/pizza.jpg',
                  ),
                ),
                SizedBox(
                  width: 320,
                  height: 180,
                  child: MenuItemImage(
                    item: _item('Chicken Biryani', 'desi'),
                    size: null,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      // In tests every network request fails, so the link item shows its
      // built-in picture too: four pictures, no error icon.
      expect(find.byType(FoodArtView), findsNWidgets(4));
      expect(find.byIcon(Icons.lunch_dining), findsOneWidget);
      expect(find.byIcon(Icons.local_pizza), findsOneWidget);
      expect(find.byIcon(Icons.broken_image), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('picture dialog validates the link and returns the choice', (
    tester,
  ) async {
    MenuPictureChoice? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showMenuPictureDialog(
                context,
                _item('Cold Coffee', 'beverage'),
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Automatic (Coffee)'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'www.bad-link');
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.textContaining('https://'), findsWidgets);
    expect(result, isNull);

    await tester.enterText(find.byType(TextFormField), '');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(result, isNotNull);
    expect(result!.imageKey, isNull);
    expect(result!.imageUrl, isNull);
  });

  testWidgets('missing food photos are never requested', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MenuItemImage(item: _item('Chicken Biryani', 'desi')),
        ),
      ),
    );
    // Let the asset list load.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    // No photos are bundled, so only the drawn picture is shown and no
    // assets/food/... file is asked for (that caused 404s on web).
    expect(FoodPhotos.available.value, isEmpty);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName.startsWith('assets/food/'),
      ),
      findsNothing,
    );
    expect(find.byType(FoodArtView), findsOneWidget);
  });
}
