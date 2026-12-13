import 'package:flutter/material.dart';

import '../../models/menu_item.dart';
import '../../theme/app_theme.dart';
import 'food_art.dart';
import 'menu_item_image.dart';

/// The picture choice for a menu item: a built-in picture (null = automatic)
/// and an optional https photo link.
class MenuPictureChoice {
  const MenuPictureChoice({this.imageKey, this.imageUrl});

  final String? imageKey;
  final String? imageUrl;
}

/// Form fields for choosing a menu item's picture, with a live preview.
/// Used in the "Add Menu Item" form and in [showMenuPictureDialog].
class MenuPictureFields extends StatelessWidget {
  const MenuPictureFields({
    super.key,
    required this.name,
    required this.type,
    required this.imageKey,
    required this.urlController,
    required this.onKeyChanged,
  });

  /// Current name and type, so "Automatic" can preview the right picture.
  final String name;
  final String type;
  final String? imageKey;
  final TextEditingController urlController;
  final ValueChanged<String?> onKeyChanged;

  static String? validateUrl(String? value) {
    final url = value?.trim() ?? '';
    if (url.isEmpty) return null;
    if (url.length > CanteenMenuItem.maxImageUrlLength ||
        !CanteenMenuItem.isValidImageUrl(url)) {
      return 'Use a full link that starts with https://';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final auto = FoodArt.resolve(name: name, type: type);
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: urlController,
      builder: (context, url, _) {
        final previewUrl =
            validateUrl(url.text) == null && url.text.trim().isNotEmpty
            ? url.text.trim()
            : null;
        final preview = CanteenMenuItem(
          id: 'preview',
          name: name.isEmpty ? 'New item' : name,
          price: 0,
          preparationMinutes: 1,
          type: type,
          imageKey: imageKey,
          imageUrl: previewUrl,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MenuItemImage(
                  key: ValueKey(previewUrl),
                  item: preview,
                  size: 72,
                ),
                const SizedBox(width: AppSpacing.gutterSm),
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: imageKey,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Picture'),
                    items: [
                      DropdownMenuItem<String?>(
                        value: null,
                        child: Text(
                          'Automatic (${auto.label})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      for (final s in FoodArt.styles)
                        DropdownMenuItem<String?>(
                          value: s.key,
                          child: Row(
                            children: [
                              Icon(s.icon, size: 18, color: s.to),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  s.label,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    onChanged: onKeyChanged,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.gutterSm),
            TextFormField(
              controller: urlController,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Photo link (optional)',
                hintText: 'https://...',
                helperText:
                    'Leave empty to use the picture above. If the link does '
                    'not load, the picture above is shown.',
                helperMaxLines: 2,
              ),
              validator: validateUrl,
            ),
          ],
        );
      },
    );
  }
}

/// Dialog to change the picture of an existing item. Returns null when
/// cancelled.
Future<MenuPictureChoice?> showMenuPictureDialog(
  BuildContext context,
  CanteenMenuItem item,
) {
  return showDialog<MenuPictureChoice>(
    context: context,
    builder: (_) => _MenuPictureDialog(item: item),
  );
}

class _MenuPictureDialog extends StatefulWidget {
  const _MenuPictureDialog({required this.item});

  final CanteenMenuItem item;

  @override
  State<_MenuPictureDialog> createState() => _MenuPictureDialogState();
}

class _MenuPictureDialogState extends State<_MenuPictureDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _url = TextEditingController(text: widget.item.imageUrl ?? '');
  late String? _key = FoodArt.byKey(widget.item.imageKey)?.key;

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Picture for ${widget.item.name}'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: MenuPictureFields(
            name: widget.item.name,
            type: widget.item.type,
            imageKey: _key,
            urlController: _url,
            onKeyChanged: (v) => setState(() => _key = v),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            final url = _url.text.trim();
            Navigator.pop(
              context,
              MenuPictureChoice(
                imageKey: _key,
                imageUrl: url.isEmpty ? null : url,
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
