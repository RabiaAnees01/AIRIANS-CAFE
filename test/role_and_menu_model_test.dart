import 'package:flutter_test/flutter_test.dart';

import 'package:aumc_cafeteria/models/food_item.dart';
import 'package:aumc_cafeteria/services/cafeteria_service.dart';

void main() {
  group('account roles', () {
    test('normalizes legacy role capitalization for routing', () {
      expect(CafeteriaService.normalizeRole('Vendor'), 'vendor');
      expect(CafeteriaService.roleRoute('Admin'), '/admin-alerts');
    });
  });

  group('menu item availability', () {
    test('seeds a full menu across food and drink categories', () {
      expect(FoodItem.samples.length, greaterThan(4));
      expect(
        FoodItem.samples.map((item) => item.category).toSet(),
        containsAll(['Desi', 'Fast Food', 'Drinks']),
      );
      expect(
        FoodItem.samples.every(
          (item) =>
              (item.imageUrl ??
                      FoodItem.defaultImageFor(item.name, item.category))
                  .startsWith('https://'),
        ),
        isTrue,
      );
    });

    test('requires an assigned vendor and positive stock to place orders', () {
      final unassigned = FoodItem.fromMap('tea', {
        'name': 'Tea',
        'category': 'Drinks',
        'price': 50,
        'inStock': true,
      });
      final available = FoodItem.fromMap('tea', {
        'name': 'Tea',
        'category': 'Drinks',
        'price': 50,
        'inStock': true,
        'stockQuantity': 3,
        'ownerVendorId': 'vendor-1',
      });
      final depleted = FoodItem.fromMap('tea', {
        'name': 'Tea',
        'category': 'Drinks',
        'price': 50,
        'inStock': true,
        'stockQuantity': 0,
        'ownerVendorId': 'vendor-1',
      });

      expect(unassigned.isOrderable, isFalse);
      expect(available.isOrderable, isTrue);
      expect(depleted.isOrderable, isFalse);
    });

    test('matches missing or blank image URLs to food-category fallbacks', () {
      final item = FoodItem.fromMap('custom-drink', {
        'name': 'Custom cooler',
        'category': 'Drinks',
        'imageUrl': ' ',
        'imageAsset': 'assets/images/custom-drink.jpg',
      });

      expect(item.imageUrl, isNull);
      expect(item.imageAsset, 'assets/images/custom-drink.jpg');
      expect(
        FoodItem.defaultImageFor(item.name, item.category),
        contains('photo-1544145945-f90425340c7e'),
      );
      expect(
        FoodItem.fallbackAssetFor(item.name, item.category),
        'assets/images/drinks-fallback.jpg',
      );
    });

    test('reads the optional featured-deal flag', () {
      final deal = FoodItem.fromMap('deal-item', {
        'name': 'Special',
        'category': 'Desi',
        'price': 100,
        'isDeal': true,
      });
      final regular = FoodItem.fromMap('regular-item', {
        'name': 'Regular',
        'category': 'Desi',
        'price': 100,
      });

      expect(deal.isDeal, isTrue);
      expect(regular.isDeal, isFalse);
    });
  });

  group('order pricing', () {
    test('applies quantity to items and each selected add-on', () {
      expect(
        CafeteriaService.calculateOrderTotal(
          unitPrice: 450,
          itemCount: 2,
          addOns: const ['Extra Cheese', 'Drink'],
        ),
        1100,
      );
    });

    test('rejects invalid quantities and add-ons', () {
      expect(
        () => CafeteriaService.calculateOrderTotal(
          unitPrice: 450,
          itemCount: 0,
          addOns: const [],
        ),
        throwsArgumentError,
      );
      expect(
        () => CafeteriaService.calculateOrderTotal(
          unitPrice: 450,
          itemCount: 1,
          addOns: const ['Unsupported'],
        ),
        throwsArgumentError,
      );
    });
  });
}
