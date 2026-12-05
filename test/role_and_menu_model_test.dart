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
  });
}
