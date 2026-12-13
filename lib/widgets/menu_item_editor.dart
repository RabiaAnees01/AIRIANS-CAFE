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
    barrierDismissible: true,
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
  late final TextEditingController _imageUrl = TextEditingController(
    text:
        widget.item?.imageUrl ??
        FoodItem.defaultImageFor(
          widget.item?.name ?? '',
          widget.item?.category ?? '',
        ),
  );
  late final TextEditingController _description = TextEditingController(
    text: widget.item?.description ?? '',
  );
  late final TextEditingController _quantity = TextEditingController(
    text: widget.item?.stockQuantity?.toString() ?? '',
  );
  late bool _available = widget.item?.inStock ?? true;
  late bool _isDeal = widget.item?.isDeal ?? false;
  final _picker = ImagePicker();
  Uint8List? _selectedImageBytes;
  String? _selectedImageMimeType;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _category.dispose();
    _imageUrl.dispose();
    _description.dispose();
    _quantity.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final price = int.parse(_price.text.trim());
      final quantityText = _quantity.text.trim();
      final quantity = quantityText.isEmpty ? null : int.parse(quantityText);
      final messenger = ScaffoldMessenger.of(context);
      late final bool imageUploaded;
      if (widget.item == null) {
        imageUploaded = await CafeteriaService.instance.addMenuItem(
          name: _name.text,
          price: price,
          category: _category.text.trim().isEmpty
              ? 'Other'
              : _category.text.trim(),
          inStock: _available,
          description: _description.text,
          isDeal: _isDeal,
          imageUrl: _imageUrl.text.trim(),
          stockQuantity: quantity,
          imageBytes: _selectedImageBytes,
          imageMimeType: _selectedImageMimeType,
        );
      } else {
        imageUploaded = await CafeteriaService.instance.updateMenuItem(
          itemId: widget.item!.id,
          name: _name.text,
          category: _category.text.trim().isEmpty
              ? 'Other'
              : _category.text.trim(),
          description: _description.text,
          price: price,
          inStock: _available,
          stockQuantity: quantity,
          isDeal: _isDeal,
          imageUrl: _imageUrl.text.trim(),
          imageBytes: _selectedImageBytes,
          imageMimeType: _selectedImageMimeType,
        );
      }
      if (mounted) {
        if (_selectedImageBytes != null && !imageUploaded) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text(
                'Photo upload was unavailable. The menu item was saved with a placeholder image.',
              ),
            ),
          );
        } else {
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                widget.item == null
                    ? 'Menu item added successfully.'
                    : 'Menu item updated successfully.',
              ),
            ),
          );
        }
        Navigator.pop(context);
      }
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
      }
    } finally {
      if (mounted) setState(() => _saving = false);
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

  String? _validateImageUrl(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final uri = Uri.tryParse(value.trim());
    return uri == null ||
            !const ['http', 'https'].contains(uri.scheme) ||
            uri.host.isEmpty
        ? 'Enter a valid image URL'
        : null;
  }

  FoodItem _previewItem() => FoodItem.fromMap('preview', {
    'name': _name.text.trim().isEmpty ? 'Menu item' : _name.text.trim(),
    'category': _category.text.trim().isEmpty ? 'Other' : _category.text.trim(),
    'imageUrl': _imageUrl.text.trim(),
  });

  void _selectPreset(String url) {
    setState(() {
      _imageUrl.text = url;
      _selectedImageBytes = null;
      _selectedImageMimeType = null;
    });
  }

  double _editorHeight(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final availableHeight =
        mediaQuery.size.height - mediaQuery.viewInsets.bottom - 48;
    final preferredHeight = mediaQuery.size.height * 0.85;
    final safeAvailableHeight = availableHeight < 0 ? 0.0 : availableHeight;
    return safeAvailableHeight < preferredHeight
        ? safeAvailableHeight
        : preferredHeight;
  }

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: SizedBox(
        width: (MediaQuery.sizeOf(context).width - 32)
            .clamp(0.0, 560.0)
            .toDouble(),
        height: _editorHeight(context),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  widget.item == null ? 'Add Menu Item' : 'Update Menu Item',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: _name,
                        decoration: const InputDecoration(
                          labelText: 'Item name',
                        ),
                        validator: (value) => _required(value, 'an item name'),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _category,
                        decoration: const InputDecoration(
                          labelText: 'Category (optional)',
                        ),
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
                                  ? Image.memory(
                                      _selectedImageBytes!,
                                      fit: BoxFit.cover,
                                    )
                                  : FoodItemImage(
                                      item: _previewItem(),
                                      imageUrl: _imageUrl.text,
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
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Quick-pick food photos',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                      ),
                      const SizedBox(height: 7),
                      SizedBox(
                        height: 82,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: FoodItem.imagePresets.entries.map((preset) {
                            final selected = _imageUrl.text == preset.value;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(9),
                                onTap: _saving
                                    ? null
                                    : () => _selectPreset(preset.value),
                                child: Container(
                                  width: 76,
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: selected
                                          ? AppTheme.amber
                                          : AppTheme.border,
                                      width: selected ? 2 : 1,
                                    ),
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: Column(
                                    children: [
                                      Expanded(
                                        child: FoodItemImage(
                                          item: _previewItem(),
                                          imageUrl: preset.value,
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        preset.key,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 10),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _imageUrl,
                        keyboardType: TextInputType.url,
                        decoration: const InputDecoration(
                          labelText: 'Custom image URL (optional)',
                          hintText: 'https://...',
                        ),
                        validator: _validateImageUrl,
                        onChanged: (_) => setState(() {
                          _selectedImageBytes = null;
                          _selectedImageMimeType = null;
                        }),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _price,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Price (Rs.)',
                        ),
                        validator: (value) => _validateNumber(value, 'a price'),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _quantity,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Stock quantity (optional)',
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? null
                            : _validateNumber(value, 'a stock quantity'),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Available for ordering'),
                        value: _available,
                        onChanged: (value) =>
                            setState(() => _available = value),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Featured deal'),
                        subtitle: const Text(
                          'Show this item in the Deals category without changing its price.',
                        ),
                        value: _isDeal,
                        onChanged: _saving
                            ? null
                            : (value) => setState(() => _isDeal = value),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Flexible(
                    fit: FlexFit.loose,
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
<<<<<<< HEAD
                    fit: FlexFit.loose,
=======
>>>>>>> origin/main
                    child: ElevatedButton(
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Save'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
