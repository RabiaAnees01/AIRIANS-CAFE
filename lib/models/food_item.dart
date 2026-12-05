import 'package:material_ui/material_ui.dart';

class FoodItem {
  const FoodItem({
    required this.id,
    required this.name,
    required this.price,
    required this.category,
    required this.icon,
    this.imageUrl,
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
  final String? imageUrl;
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
      imageUrl: (data['imageUrl'] as String?)?.trim().isNotEmpty == true
          ? (data['imageUrl'] as String).trim()
          : defaultImageFor(name, category),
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

  static String defaultImageFor(String name, String category) {
    final normalized = '$name $category'.toLowerCase();
    if (normalized.contains('pizza')) {
      return 'https://images.unsplash.com/photo-1513104890138-7c749659a591?w=800&auto=format&fit=crop&q=80';
    }
    if (normalized.contains('burger')) {
      return 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=800&auto=format&fit=crop&q=80';
    }
    if (normalized.contains('biryani') || normalized.contains('rice')) {
      return 'https://images.unsplash.com/photo-1563379091339-03246963d51a?w=800&auto=format&fit=crop&q=80';
    }
    if (normalized.contains('drink') ||
        normalized.contains('juice') ||
        normalized.contains('lassi')) {
      return 'https://images.unsplash.com/photo-1544145945-f90425340c7e?w=800&auto=format&fit=crop&q=80';
    }
    if (normalized.contains('fries')) {
      return 'https://images.unsplash.com/photo-1573080496219-bb080dd4f877?w=800&auto=format&fit=crop&q=80';
    }
    if (normalized.contains('samosa')) {
      return 'https://images.unsplash.com/photo-1601050690597-df0568f70950?w=800&auto=format&fit=crop&q=80';
    }
    if (normalized.contains('sandwich')) {
      return 'https://images.unsplash.com/photo-1553909489-cd47e0ef937f?w=800&auto=format&fit=crop&q=80';
    }
    if (normalized.contains('tea') || normalized.contains('chai')) {
      return 'https://images.unsplash.com/photo-1571934811356-5cc061b6821f?w=800&auto=format&fit=crop&q=80';
    }
    return 'https://images.unsplash.com/photo-1547592180-85f173990554?w=800&auto=format&fit=crop&q=80';
  }

  static const pizza = FoodItem(
    id: 'pizza',
    name: 'Pizza',
    price: 450,
    category: 'Fast Food',
    icon: Icons.local_pizza_outlined,
    imageUrl: 'https://images.unsplash.com/photo-1513104890138-7c749659a591?w=800&auto=format&fit=crop&q=80',
  );
  static const burger = FoodItem(
    id: 'chicken_burger',
    name: 'Chicken Burger',
    price: 250,
    category: 'Fast Food',
    icon: Icons.lunch_dining_outlined,
    imageUrl: 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=800&auto=format&fit=crop&q=80',
  );
  static const biryani = FoodItem(
    id: 'chicken_biryani',
    name: 'Chicken Biryani',
    price: 350,
    category: 'Desi',
    icon: Icons.rice_bowl_outlined,
    imageUrl: 'https://images.unsplash.com/photo-1563379091339-03246963d51a?w=800&auto=format&fit=crop&q=80',
  );
  static const drink = FoodItem(
    id: 'cold_drink',
    name: 'Cold Drink',
    price: 100,
    category: 'Drinks',
    icon: Icons.local_drink_outlined,
    imageUrl: 'https://images.unsplash.com/photo-1544145945-f90425340c7e?w=800&auto=format&fit=crop&q=80',
  );

  static const samosa = FoodItem(
    id: 'vegetable_samosa',
    name: 'Vegetable Samosa',
    price: 80,
    category: 'Desi',
    icon: Icons.local_dining_outlined,
    imageUrl: 'https://images.unsplash.com/photo-1601050690597-df0568f70950?w=800&auto=format&fit=crop&q=80',
  );
  static const chickenRoll = FoodItem(
    id: 'chicken_roll',
    name: 'Chicken Roll',
    price: 180,
    category: 'Fast Food',
    icon: Icons.lunch_dining_outlined,
  );
  static const fries = FoodItem(
    id: 'masala_fries',
    name: 'Masala Fries',
    price: 120,
    category: 'Fast Food',
    icon: Icons.fastfood_outlined,
  );
  static const sandwich = FoodItem(
    id: 'club_sandwich',
    name: 'Club Sandwich',
    price: 220,
    category: 'Fast Food',
    icon: Icons.lunch_dining_outlined,
    imageUrl: 'https://images.unsplash.com/photo-1553909489-cd47e0ef937f?w=800&auto=format&fit=crop&q=80',
  );
  static const chickenKarahi = FoodItem(
    id: 'chicken_karahi',
    name: 'Chicken Karahi',
    price: 400,
    category: 'Desi',
    icon: Icons.rice_bowl_outlined,
  );
  static const daalChawal = FoodItem(
    id: 'daal_chawal',
    name: 'Daal Chawal',
    price: 200,
    category: 'Desi',
    icon: Icons.rice_bowl_outlined,
  );
  static const chai = FoodItem(
    id: 'chai',
    name: 'Chai',
    price: 60,
    category: 'Drinks',
    icon: Icons.local_cafe_outlined,
    imageUrl: 'https://images.unsplash.com/photo-1571934811356-5cc061b6821f?w=800&auto=format&fit=crop&q=80',
  );
  static const freshJuice = FoodItem(
    id: 'fresh_juice',
    name: 'Fresh Juice',
    price: 140,
    category: 'Drinks',
    icon: Icons.local_drink_outlined,
  );

  static const List<FoodItem> samples = [
    pizza,
    burger,
    biryani,
    drink,
    samosa,
    chickenRoll,
    fries,
    sandwich,
    chickenKarahi,
    daalChawal,
    chai,
    freshJuice,
  ];
}
