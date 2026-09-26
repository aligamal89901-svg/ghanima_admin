import 'package:flutter_test/flutter_test.dart';
import 'package:ghanima_admin/core/controllers/products_controller.dart';
import 'package:ghanima_admin/core/controllers/settings_controller.dart';
import 'package:ghanima_admin/core/models/product_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Products controller loads defaults, adds and deletes', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = ProductsController();
    await controller.load();
    expect(controller.items.length, 2);

    await controller.add(const Product(
      id: 'p9',
      name: 'منتج تجريبي',
      price: 3,
      unit: 'حبة',
      categoryId: 'veg',
      description: 'وصف تجريبي',
    ));
    expect(controller.items.length, 3);

    await controller.delete('p9');
    expect(controller.items.length, 2);
  });

  test('Settings controller loads default shifts', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = SettingsController();
    await controller.load();
    expect(controller.settings, isNotNull);
    expect(controller.settings!.shifts.length, 2);
  });
}