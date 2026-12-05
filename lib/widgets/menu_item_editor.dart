import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../models/food_item.dart';
import '../services/cafeteria_service.dart';
import '../theme/app_theme.dart';
import 'food_item_image.dart';

Future<void> showMenuItemEditor(BuildContext context, {FoodItem? item}) async {
  await showDialog<void>(
    context: context,
    builder: (_) => MenuItemEditorDialog(item: item),
  );
}

class MenuItemEditorDialog extends StatefulWidget {
  const MenuItemEditorDialog({this.item, super.key});

  final FoodItem? item;

  @override
  State<MenuItemEditorDialog> createState() => _MenuItemEditorDialogState();
}

class _MenuItemEditorDialogState extends State<MenuItemEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(
    text: widget.item?.name ?? '',
  );
  late final TextEditingController _price = TextEditingController(
    text: widget.item?.price.toString() ?? '',
  );
  late final TextEditingController _category = TextEditingController(
    text: widget.item?.category ?? '',
  );
  late final TextEditingController _description = TextEditingController(
    text: widget.item?.description ?? '',
  );
  late final TextEditingController _quantity = TextEditingController(
    text: widget.item?.stockQuantity?.toString() ?? '',
  );
  late bool _available = widget.item?.inStock ?? true;
  final _picker = ImagePicker();
  Uint8List? _selectedImageBytes;
  String? _selectedImageMimeType;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _category.dispose();
    _description.dispose();
    _quantity.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final price = int.parse(_price.text.trim());
      final quantityText = _quantity.text.trim();
      final quantity = quantityText.isEmpty ? null : int.parse(quantityText);
      if (widget.item == null) {
        await CafeteriaService.instance.addMenuItem(
          name: _name.text,
          price: price,
          category: _category.text,
          inStock: _available,
          description: _description.text,
          stockQuantity: quantity,
          imageBytes: _selectedImageBytes,
          imageMimeType: _selectedImageMimeType,
        );
      } else {
        await CafeteriaService.instance.updateMenuItem(
          itemId: widget.item!.id,
          name: _name.text,
          category: _category.text,
          description: _description.text,
          price: price,
          inStock: _available,
          stockQuantity: quantity,
          imageBytes: _selectedImageBytes,
          imageMimeType: _selectedImageMimeType,
        );
      }
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Unable to save menu item: '
              '${CafeteriaService.friendlyError(error)}',
            ),
          ),
        );
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _pickImage() async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      if (!mounted) return;
      setState(() {
        _selectedImageBytes = bytes;
        _selectedImageMimeType = image.mimeType;
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Unable to select image: '
              '${CafeteriaService.friendlyError(error)}',
            ),
          ),
        );
      }
    }
  }

  String? _required(String? value, String label) =>
      value == null || value.trim().isEmpty ? 'Enter $label' : null;

  String? _validateNumber(String? value, String label) {
    if (value == null || value.trim().isEmpty) return 'Enter $label';
    final parsed = int.tryParse(value.trim());
    return parsed == null || parsed < 0
        ? 'Enter a non-negative whole number'
        : null;
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.item == null ? 'Add Menu Item' : 'Update Menu Item'),
    content: SingleChildScrollView(
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Item name'),
              validator: (value) => _required(value, 'an item name'),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              validator: (value) => _required(value, 'a category'),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _description,
              minLines: 1,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                SizedBox(
                  width: 96,
                  height: 82,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: _selectedImageBytes != null
                        ? Image.memory(_selectedImageBytes!, fit: BoxFit.cover)
                        : widget.item == null
                        ? ColoredBox(
                            color: AppTheme.background,
                            child: Icon(
                              FoodItem.iconFor(_name.text, _category.text),
                              color: AppTheme.navy,
                              size: 34,
                            ),
                          )
                        : FoodItemImage(
                            item: widget.item!,
                            borderRadius: BorderRadius.zero,
                          ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _saving ? null : _pickImage,
                    icon: const Icon(Icons.photo_library_outlined),
                    label: Text(
                      _selectedImageBytes == null
                          ? 'Choose food photo'
                          : 'Change photo',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _price,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Price (Rs.)'),
              validator: (value) => _validateNumber(value, 'a price'),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _quantity,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Stock quantity (optional)',
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? null
                  : _validateNumber(value, 'a stock quantity'),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Available for ordering'),
              value: _available,
              onChanged: (value) => setState(() => _available = value),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      ElevatedButton(
        onPressed: _saving ? null : _save,
        child: _saving
            ? const SizedBox(
                height: 18,
                width: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('Save'),
      ),
    ],
  );
}
