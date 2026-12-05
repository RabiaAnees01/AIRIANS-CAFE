import 'package:material_ui/material_ui.dart';

class FoodItem {
  const FoodItem({
    required this.id,
    required this.name,
    required this.price,
    required this.category,
    required this.icon,
    this.inStock = true,
    this.description = '',
    this.stockQuantity,
    this.ownerVendorId,
  });

  final String id;
  final String name;
  final int price;
  final String category;
  final IconData icon;
  final bool inStock;
  final String description;
  final int? stockQuantity;
  final String? ownerVendorId;

  bool get isOrderable =>
      inStock &&
      ownerVendorId?.isNotEmpty == true &&
      (stockQuantity == null || stockQuantity! > 0);

  factory FoodItem.fromMap(String id, Map<String, dynamic> data) {
    final category = data['category'] as String? ?? 'Other';
    final name = data['name'] as String? ?? 'Menu item';
    return FoodItem(
      id: id,
      name: name,
      price: (data['price'] as num?)?.toInt() ?? 0,
      category: category,
      icon: iconFor(name, category),
      inStock: data['inStock'] as bool? ?? false,
      description: data['description'] as String? ?? '',
      stockQuantity: (data['stockQuantity'] as num?)?.toInt(),
      ownerVendorId: data['ownerVendorId'] as String?,
    );
  }

  static IconData iconFor(String name, String category) {
    final normalized = name.toLowerCase();
    if (normalized.contains('pizza')) return Icons.local_pizza_outlined;
    if (normalized.contains('burger')) return Icons.lunch_dining_outlined;
    if (normalized.contains('biryani')) return Icons.rice_bowl_outlined;
    if (category.toLowerCase() == 'drinks') return Icons.local_drink_outlined;
    return Icons.restaurant_menu;
  }

  static const pizza = FoodItem(
    id: 'pizza',
    name: 'Pizza',
    price: 450,
    category: 'Fast Food',
    icon: Icons.local_pizza_outlined,
  );
  static const burger = FoodItem(
    id: 'chicken_burger',
    name: 'Chicken Burger',
    price: 250,
    category: 'Fast Food',
    icon: Icons.lunch_dining_outlined,
  );
  static const biryani = FoodItem(
    id: 'chicken_biryani',
    name: 'Chicken Biryani',
    price: 350,
    category: 'Desi',
    icon: Icons.rice_bowl_outlined,
  );
  static const drink = FoodItem(
    id: 'cold_drink',
    name: 'Cold Drink',
    price: 100,
    category: 'Drinks',
    icon: Icons.local_drink_outlined,
  );

  static const List<FoodItem> samples = [pizza, burger, biryani, drink];
}
