import 'package:material_ui/material_ui.dart';

class FoodItem {
  const FoodItem({
    required this.id,
    required this.name,
    required this.price,
    required this.category,
    required this.icon,
    this.imageUrl,
    this.imageAsset,
    this.inStock = true,
    this.description = '',
    this.stockQuantity,
    this.ownerVendorId,
    this.isDeal = false,
  });

  final String id;
  final String name;
  final int price;
  final String category;
  final IconData icon;
  final String? imageUrl;
  final String? imageAsset;
  final bool inStock;
  final String description;
  final int? stockQuantity;
  final String? ownerVendorId;
  final bool isDeal;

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
          : null,
      imageAsset: (data['imageAsset'] as String?)?.trim().isNotEmpty == true
          ? (data['imageAsset'] as String).trim()
          : null,
      inStock: data['inStock'] as bool? ?? false,
      description: data['description'] as String? ?? '',
      stockQuantity: (data['stockQuantity'] as num?)?.toInt(),
      ownerVendorId: data['ownerVendorId'] as String?,
      isDeal: data['isDeal'] as bool? ?? false,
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
    if (normalized.contains('biryani') ||
        normalized.contains('rice') ||
        normalized.contains('karahi') ||
        normalized.contains('daal') ||
        normalized.contains('curry')) {
      return 'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?w=800&auto=format&fit=crop&q=80';
    }
    if (normalized.contains('drink') ||
        normalized.contains('juice') ||
        normalized.contains('lassi')) {
      return 'https://images.unsplash.com/photo-1544145945-f90425340c7e?w=800&auto=format&fit=crop&q=80';
    }
    if (normalized.contains('fries')) {
      return 'https://images.unsplash.com/photo-1573080496219-bb080dd4f877?w=800&auto=format&fit=crop&q=80';
    }
    if (normalized.contains('samosa') ||
        normalized.contains('pakora') ||
        normalized.contains('snack')) {
      return 'https://images.unsplash.com/photo-1601050690597-df0568f70950?w=800&auto=format&fit=crop&q=80';
    }
    if (normalized.contains('sandwich')) {
      return 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=800&auto=format&fit=crop&q=80';
    }
    if (normalized.contains('tea') || normalized.contains('chai')) {
      return 'https://images.unsplash.com/photo-1571934811356-5cc061b6821f?w=800&auto=format&fit=crop&q=80';
    }
    if (normalized.contains('desi')) {
      return 'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?w=800&auto=format&fit=crop&q=80';
    }
    if (normalized.contains('fast food')) {
      return 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=800&auto=format&fit=crop&q=80';
    }
    if (normalized.contains('snack')) {
      return 'https://images.unsplash.com/photo-1601050690597-df0568f70950?w=800&auto=format&fit=crop&q=80';
    }
    return 'https://images.unsplash.com/photo-1547592180-85f173990554?w=800&auto=format&fit=crop&q=80';
  }

  static String fallbackAssetFor(String name, String category) {
    final normalized = '$name $category'.toLowerCase();
    if (normalized.contains('drink') ||
        normalized.contains('juice') ||
        normalized.contains('lassi') ||
        normalized.contains('tea') ||
        normalized.contains('chai')) {
      return 'assets/images/drinks-fallback.jpg';
    }
    if (normalized.contains('samosa') ||
        normalized.contains('pakora') ||
        normalized.contains('snack') ||
        normalized.contains('fries')) {
      return 'assets/images/snacks-fallback.jpg';
    }
    if (normalized.contains('desi') ||
        normalized.contains('biryani') ||
        normalized.contains('rice') ||
        normalized.contains('karahi') ||
        normalized.contains('daal') ||
        normalized.contains('curry')) {
      return 'assets/images/desi-fallback.jpg';
    }
    if (normalized.contains('fast food') ||
        normalized.contains('burger') ||
        normalized.contains('pizza') ||
        normalized.contains('sandwich') ||
        normalized.contains('roll')) {
      return 'assets/images/fast-food-fallback.jpg';
    }
    return 'assets/images/food-fallback.jpg';
  }

  static const Map<String, String> imagePresets = {
    'Biryani': 'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?w=800&auto=format&fit=crop&q=80',
    'Burger': 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=800&auto=format&fit=crop&q=80',
    'Pizza': 'https://images.unsplash.com/photo-1513104890138-7c749659a591?w=800&auto=format&fit=crop&q=80',
    'Drinks': 'https://images.unsplash.com/photo-1544145945-f90425340c7e?w=800&auto=format&fit=crop&q=80',
    'Samosa': 'https://images.unsplash.com/photo-1601050690597-df0568f70950?w=800&auto=format&fit=crop&q=80',
    'Tea': 'https://images.unsplash.com/photo-1571934811356-5cc061b6821f?w=800&auto=format&fit=crop&q=80',
  };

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
    imageUrl: 'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?w=800&auto=format&fit=crop&q=80',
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
    imageUrl: 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=800&auto=format&fit=crop&q=80',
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
