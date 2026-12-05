import 'package:material_ui/material_ui.dart';

class FoodItem {
  const FoodItem({
    required this.name,
    required this.price,
    required this.category,
    required this.icon,
    this.inStock = true,
  });

  final String name;
  final int price;
  final String category;
  final IconData icon;
  final bool inStock;

  static const pizza = FoodItem(
    name: 'Pizza',
    price: 450,
    category: 'Fast Food',
    icon: Icons.local_pizza_outlined,
  );
  static const burger = FoodItem(
    name: 'Chicken Burger',
    price: 250,
    category: 'Fast Food',
    icon: Icons.lunch_dining_outlined,
  );
  static const biryani = FoodItem(
    name: 'Chicken Biryani',
    price: 350,
    category: 'Desi',
    icon: Icons.rice_bowl_outlined,
  );
  static const drink = FoodItem(
    name: 'Cold Drink',
    price: 100,
    category: 'Drinks',
    icon: Icons.local_drink_outlined,
  );

  static const List<FoodItem> samples = [pizza, burger, biryani, drink];
}
