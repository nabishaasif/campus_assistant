import 'package:flutter/material.dart';

import '../services/canteen_service.dart';
import '../widgets/canteen/menu_item_image.dart';
import '../widgets/canteen/menu_picture_editor.dart';

class EditCafeScreen extends StatefulWidget {
  const EditCafeScreen({super.key, required this.cafe, required this.cafeName});

  final CafeLocation cafe;
  final String cafeName;

  @override
  State<EditCafeScreen> createState() => _EditCafeScreenState();
}

class _EditCafeScreenState extends State<EditCafeScreen> {
  late final _service = CanteenService(cafe: widget.cafe);
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _preparationController = TextEditingController();
  final _imageUrlController = TextEditingController();
  late final Stream<List<CanteenMenuItem>> _menuStream = _service.watchMenu();

  String _selectedType = CanteenMenuItem.types.first;
  bool _isSaving = false;

  /// Built-in picture for the new item; null = automatic from the name.
  String? _imageKey;

  /// Bumped after each add so the picture fields reset.
  int _formRound = 0;

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _preparationController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _addItem() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await _service.addMenuItem(
        name: _nameController.text,
        price: double.parse(_priceController.text.trim()),
        preparationMinutes: int.parse(_preparationController.text.trim()),
        type: _selectedType,
        imageKey: _imageKey,
        imageUrl: _imageUrlController.text,
      );
      if (!mounted) return;
      _nameController.clear();
      _priceController.clear();
      _preparationController.clear();
      _imageUrlController.clear();
      setState(() {
        _imageKey = null;
        _formRound++;
      });
      _showMessage('Menu item added.');
    } catch (error) {
      _showMessage('Could not add menu item: $error');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _removeItem(CanteenMenuItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove menu item?'),
        content: Text('Remove ${item.name} from the menu?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _service.removeMenuItem(item.id);
      _showMessage('Menu item removed.');
    } catch (error) {
      _showMessage('Could not remove menu item: $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Edit ${widget.cafeName} Menu')),
      body: StreamBuilder<List<CanteenMenuItem>>(
        stream: _menuStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Could not load menu: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _addItemForm(),
              const SizedBox(height: 24),
              Text('Menu Items', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              if (snapshot.data!.isEmpty)
                const Text('There are no menu items yet.')
              else
                ...snapshot.data!.map(_menuItemCard),
            ],
          );
        },
      ),
    );
  }

  Widget _addItemForm() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Add Menu Item',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Item name'),
                validator: _requiredValidator,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _priceController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Price (Rs.)'),
                validator: (value) {
                  final price = double.tryParse(value ?? '');
                  return price == null || !price.isFinite || price < 0
                      ? 'Enter a valid price'
                      : null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _preparationController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Preparation time (minutes)',
                ),
                validator: (value) {
                  final minutes = int.tryParse(value ?? '');
                  return minutes == null || minutes < 1 || minutes > 1440
                      ? 'Enter a time from 1 to 1440 minutes'
                      : null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedType,
                decoration: const InputDecoration(labelText: 'Type'),
                items: CanteenMenuItem.types
                    .map(
                      (type) => DropdownMenuItem(
                        value: type,
                        child: Text(_categoryLabel(type)),
                      ),
                    )
                    .toList(),
                onChanged: (type) {
                  if (type != null) setState(() => _selectedType = type);
                },
              ),
              const SizedBox(height: 16),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _nameController,
                builder: (context, name, _) => MenuPictureFields(
                  key: ValueKey(_formRound),
                  name: name.text,
                  type: _selectedType,
                  imageKey: _imageKey,
                  urlController: _imageUrlController,
                  onKeyChanged: (key) => setState(() => _imageKey = key),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _addItem,
                  child: Text(_isSaving ? 'Saving...' : 'Add Item'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _setAvailability(CanteenMenuItem item, bool value) async {
    try {
      await _service.setAvailability(item.id, value);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update ${item.name}: $error')),
      );
    }
  }

  Future<void> _changePicture(CanteenMenuItem item) async {
    final choice = await showMenuPictureDialog(context, item);
    if (choice == null || !mounted) return;
    try {
      await _service.setMenuImage(
        item.id,
        imageKey: choice.imageKey,
        imageUrl: choice.imageUrl,
      );
      _showMessage('Picture updated for ${item.name}.');
    } catch (error) {
      _showMessage('Could not update the picture: $error');
    }
  }

  Widget _menuItemCard(CanteenMenuItem item) {
    return Card(
      child: ListTile(
        leading: Tooltip(
          message: 'Change picture',
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => _changePicture(item),
            child: MenuItemImage(
              item: item,
              size: 48,
              dimmed: !item.isAvailable,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        title: Text(item.name),
        subtitle: Text(
          'Rs. ${item.price.toStringAsFixed(item.price % 1 == 0 ? 0 : 2)}'
          ' • ${_categoryLabel(item.type)}'
          ' • ${item.preparationMinutes} min',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Tooltip(
              message: item.isAvailable
                  ? 'Available. Switch off to mark sold out.'
                  : 'Sold out. Switch on to sell again.',
              child: Switch(
                value: item.isAvailable,
                onChanged: (value) => _setAvailability(item, value),
              ),
            ),
            IconButton(
              tooltip: 'Change picture',
              icon: const Icon(Icons.image_outlined),
              onPressed: () => _changePicture(item),
            ),
            IconButton(
              tooltip: 'Remove item',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _removeItem(item),
            ),
          ],
        ),
      ),
    );
  }

  String? _requiredValidator(String? value) {
    return value == null || value.trim().isEmpty ? 'Required' : null;
  }

  String _categoryLabel(String type) {
    return switch (type) {
      'fast food' => 'Fast Food',
      'desi' => 'Desi',
      'beverage' => 'Beverage',
      _ => type,
    };
  }
}
