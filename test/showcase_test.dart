import 'package:custom_backpack_designer/design.dart';
import 'package:custom_backpack_designer/main.dart';
import 'package:custom_backpack_designer/preview.dart';
import 'package:custom_backpack_designer/shop.dart';
import 'package:custom_backpack_designer/showcase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'Store keeps preset material without pickers on cards or details',
    (t) async {
      SharedPreferences.setMockInitialValues({});
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(360, 840);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(const MyApp());
      await t.pumpAndSettle();
      Future<void> tap(Finder f) async {
        await t.tap(f);
        await t.pumpAndSettle();
      }

      await tap(find.text('Cửa hàng'));
      expect(find.text('Phụ thu tùy chọn'), findsNothing);
      Design preview(String id) => t
          .widgetList<BagPreview>(find.byType(BagPreview))
          .firstWhere((w) => w.design.model == id)
          .design;
      final initial = preview('Laptop');
      expect(initial.material, 'Da PU');
      final other = preview('Urban Patchwork');
      expect(find.byTooltip('Chọn chất liệu · Laptop'), findsNothing);
      expect(find.byKey(const ValueKey('finish-Laptop-card')), findsNothing);
      await tap(find.byKey(const ValueKey('swatch-Laptop-Cát')));
      expect(preview('Laptop').material, initial.material);
      expect(preview('Urban Patchwork').sameConfig(other), isTrue);
      await tap(find.text('Laptop · 24 lít'));
      expect(find.byKey(const ValueKey('finish-Laptop-detail')), findsNothing);
      expect(find.byTooltip('Chọn chất liệu · Laptop'), findsNothing);
      final expected = showcaseDesign(productById('Laptop'), 'Cát');
      expect(
        t.widget<BagPreview>(find.byType(BagPreview).last).design.material,
        initial.material,
      );
      expect(
        find.textContaining('Màu Cát · ${money(expected.total)}'),
        findsOneWidget,
      );
      await tap(find.text('Thêm vào giỏ'));
      final shop = Shop();
      await shop.load();
      expect(shop.cart.single.design.sameConfig(expected), isTrue);
      expect(shop.total, expected.total);
    },
  );

  test('Every display color uses available trim and survives saving', () {
    for (final p in catalogProducts) {
      for (final color in showcaseColors(p)) {
        final d = showcaseDesign(p, color);
        expect(d.product.colorByName(d.color).name, color);
        expect(accentColorByName(d.accentColor).name, d.accentColor);
        expect(strapColorByName(d.strapColor).name, d.strapColor);
        expect(zipperByName(d.zipper).name, d.zipper);
        expect(d.accentColor, isNot('Đồng bộ'));
        expect(d.strapColor, isNot('Đồng bộ'));
        expect(d.sameConfig(Design.fromJson(d.toJson())), isTrue);
      }
    }
  });
  testWidgets(
    'Changing the featured body updates trim, store and cart together',
    (t) async {
      SharedPreferences.setMockInitialValues({});
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 844);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(const MyApp());
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('swatch-Laptop-Cát')));
      await t.pumpAndSettle();
      final expected = showcaseDesign(productById('Laptop'), 'Cát');
      expect(expected.accentColor, 'Kem');
      expect(expected.strapColor, 'Nâu da');
      expect(expected.zipper, 'Đồng');
      expect(
        t
            .widget<BagPreview>(find.byType(BagPreview).first)
            .design
            .sameConfig(expected),
        isTrue,
      );
      await t.tap(find.text('Cửa hàng'));
      await t.pumpAndSettle();
      await t.tap(find.text('Laptop · 24 lít'));
      await t.pumpAndSettle();
      expect(
        find.textContaining('Màu Cát · ${money(expected.total)}'),
        findsOneWidget,
      );
      await t.tap(find.text('Thêm vào giỏ'));
      await t.pumpAndSettle();
      final shop = Shop();
      await shop.load();
      expect(shop.cart.single.design.sameConfig(expected), isTrue);
      expect(shop.total, expected.total);
    },
  );
}
