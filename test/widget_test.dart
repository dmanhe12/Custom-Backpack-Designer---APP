import 'package:custom_backpack_designer/shop.dart';
import 'package:custom_backpack_designer/design.dart';
import 'package:custom_backpack_designer/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'Interior options survive undo, draft restore and cart serialization',
    (t) async {
      SharedPreferences.setMockInitialValues({});
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 850);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(const MyApp());
      await t.pumpAndSettle();
      Future<void> tap(Finder f) async {
        await t.ensureVisible(f);
        await t.pumpAndSettle();
        await t.tap(f);
        await t.pumpAndSettle();
      }

      await tap(find.text('Thiết kế'));
      await tap(find.text('Balo Mini'));
      await tap(find.text('Bên trong'));
      await tap(find.byTooltip('Navy'));
      await tap(find.text('Ngăn đệm'));
      await tap(find.byTooltip('Hoàn tác'));
      expect(
        t.widget<SwitchListTile>(find.byType(SwitchListTile).first).value,
        isFalse,
      );
      await tap(find.byTooltip('Làm lại'));
      await tap(find.text('Bộ sưu tập'));
      await tap(find.text('Bản nháp'));
      await tap(find.text('Tiếp tục'));
      await tap(find.text('Bên trong'));
      expect(find.text('Màu lớp lót · Navy'), findsOneWidget);
      await tap(find.byTooltip('Thêm vào giỏ'));
      await tap(find.byTooltip('Giỏ hàng'));
      expect(find.text('Giỏ hàng (1)'), findsOneWidget);
      final loaded = Shop();
      await loaded.load();
      expect(loaded.cart.single.design.interiorSummary, 'Navy · Ngăn đệm');
    },
  );
  testWidgets('Profile and favorites can be edited locally', (t) async {
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(const MyApp());
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Yêu thích').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Cá nhân'));
    await t.pumpAndSettle();
    await t.tap(find.text('Địa chỉ giao hàng'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField), 'Địa chỉ thử nghiệm');
    await t.tap(find.text('Lưu'));
    await t.pumpAndSettle();
    final loaded = Shop();
    await loaded.load();
    expect(loaded.address, 'Địa chỉ thử nghiệm');
    expect(loaded.favorites, contains('Laptop'));
    await t.tap(find.text('Sản phẩm yêu thích'));
    await t.pumpAndSettle();
    expect(find.text('Laptop · 24 lít'), findsOneWidget);
  });

  test('Cart preserves custom configurations and favorites', () async {
    SharedPreferences.setMockInitialValues({});
    final shop = Shop();
    final bag = Design('Campus', charm: true);
    shop.favorites.addAll(['Campus', 'Mint Green', 'Pale Trail']);
    shop.add(bag);
    shop.add(bag);
    bag.color = 'Navy';
    shop.add(bag);
    await shop.save();
    final loaded = Shop();
    await loaded.load();
    expect(loaded.quantity, 3);
    expect(loaded.cart.length, 2);
    expect(loaded.cart.first.design.color, 'Rêu');
    expect(loaded.favorites, {'Urban Patchwork', schoolModel});
    expect(loaded.total, bag.total * 3);
  });
  testWidgets('Checkout from a budget suggestion', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Chỉnh bản phối'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chỉnh bản phối'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Thêm vào giỏ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xem giỏ'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Đặt thử'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xác nhận'));
    await tester.pumpAndSettle();
    expect(find.text('Đơn hàng mô phỏng'), findsOneWidget);
  });
  testWidgets('Studio presets, history and 360 viewer', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 1000);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thiết kế'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Urban Patchwork'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Phối nhanh'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cuối tuần'));
    await tester.pumpAndSettle();
    expect(find.text('430.000 đ'), findsOneWidget);
    await tester.tap(find.byTooltip('Hoàn tác'));
    await tester.pumpAndSettle();
    expect(find.text('430.000 đ'), findsNothing);
    await tester.tap(find.byTooltip('Làm lại'));
    await tester.pumpAndSettle();
    expect(find.text('430.000 đ'), findsOneWidget);
    await tester.tap(find.byTooltip('Xem toàn màn hình'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Phóng to'));
    await tester.pumpAndSettle();
    expect(find.text('125%'), findsOneWidget);
    await tester.tap(find.text('Tự xoay'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Dừng xoay'));
    await tester.pumpAndSettle();
    expect(find.text('Tự xoay'), findsOneWidget);
  });
  testWidgets('Mobile catalog filters and opens the Rolltop editor', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 840);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cửa hàng'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Dã ngoại'));
    await tester.pumpAndSettle();
    expect(find.text('Sunbeam Adventure · 30 lít'), findsOneWidget);
    expect(find.text('Urban Patchwork · 18 lít'), findsNothing);
    await tester.enterText(find.byType(TextField), 'Rolltop');
    await tester.pumpAndSettle();
    expect(find.text('Sunbeam Adventure · 30 lít'), findsNothing);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rolltop · 26 lít'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tùy chỉnh mẫu này'));
    await tester.pumpAndSettle();
    expect(find.text('Thiết kế Rolltop'), findsOneWidget);
    expect(find.text('Chọn dáng balo (Model)'), findsNothing);
    expect(find.byTooltip('Chọn dáng cặp'), findsOneWidget);
    final zoom = tester.getCenter(find.byTooltip('Thu nhỏ 3D'));
    final download = tester.getCenter(find.text('Tải ảnh 4 mặt'));
    expect(download.dy, closeTo(zoom.dy, 1));
    expect(download.dx, greaterThan(zoom.dx));
    final views = ['Mặt trước', 'Góc 3/4', 'Hông phải', 'Hông trái', 'Mặt sau'];
    Finder button(String label) => find.widgetWithText(OutlinedButton, label);
    await tester.ensureVisible(button(views.first));
    await tester.pumpAndSettle();
    final first = tester.getCenter(button(views.first));
    expect(
      first.dy,
      greaterThan(tester.getCenter(find.text('Tải ảnh 4 mặt')).dy),
    );
    for (final label in views) {
      final target = button(label);
      expect(tester.getCenter(target).dy, closeTo(first.dy, 1));
      expect(tester.getRect(target).right, lessThanOrEqualTo(360));
      await tester.tap(target);
      await tester.pumpAndSettle();
      expect(find.text(label), findsNWidgets(2));
    }
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'Customize, replace a pocket, restore a draft and compare saved designs',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1200, 1400);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Future<void> tap(String text) async {
        await tester.tap(find.text(text).first);
        await tester.pumpAndSettle();
      }

      Future<void> restart() async {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(const MyApp());
        await tester.pumpAndSettle();
      }

      await restart();
      await tap('Thiết kế');
      await tap('Urban Patchwork');
      await tap('Túi hông');
      await tap('Bỏ túi phải và màu nhấn');
      expect(find.text('Tải ảnh 4 mặt'), findsOneWidget);
      await tap('Chọn loại túi');
      await tap('Túi bình nước');
      await tap('Chọn loại túi');
      await tap('Túi khóa kéo');
      await tap('Thay túi');
      expect(find.text('450.000 đ'), findsOneWidget);
      await restart();
      await tap('Thiết kế');
      await tap('Tiếp tục');
      expect(find.text('450.000 đ'), findsOneWidget);
      await tap('Lưu thiết kế');
      await tap('Lưu');
      await tap('Cửa hàng');
      await tap('Thiết kế');
      await tester.tap(find.text('Laptop'));
      await tester.pumpAndSettle();
      await tap('Túi hông');
      await tap('Bỏ túi phải và màu nhấn');
      await tap('Lưu thiết kế');
      await tap('Lưu');
      await restart();
      await tap('Bộ sưu tập');
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byType(Checkbox).at(i));
        await tester.pumpAndSettle();
      }
      await tap('So sánh (2/2)');
      expect(find.text('Chênh lệch: 40.000 đ'), findsOneWidget);
    },
  );
}
