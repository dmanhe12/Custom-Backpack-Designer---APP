import 'package:custom_backpack_designer/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Studio presets, history and 360 viewer', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 1000);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tự thiết kế'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Campus'));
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
    await tester.tap(find.widgetWithText(ChoiceChip, 'Dã ngoại'));
    await tester.pumpAndSettle();
    expect(find.text('Trail · 30 lít'), findsOneWidget);
    expect(find.text('Campus · 18 lít'), findsNothing);
    await tester.enterText(find.byType(TextField), 'Rolltop');
    await tester.pumpAndSettle();
    expect(find.text('Trail · 30 lít'), findsNothing);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.dragFrom(const Offset(150, 680), const Offset(0, -440));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xem mẫu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tùy chỉnh mẫu này'));
    await tester.pumpAndSettle();
    expect(find.text('Thiết kế Rolltop'), findsOneWidget);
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
      await tap('Tự thiết kế');
      await tap('Campus');
      await tap('Túi bình nước');
      await tap('Túi khóa kéo');
      await tap('Thay túi');
      expect(find.text('450.000 đ'), findsOneWidget);
      await restart();
      await tap('Tự thiết kế');
      await tap('Tiếp tục');
      expect(find.text('450.000 đ'), findsOneWidget);
      await tap('Lưu thiết kế');
      await tap('Lưu');
      await tap('Cửa hàng');
      await tap('Tự thiết kế');
      await tester.tap(find.text('Laptop'));
      await tester.pumpAndSettle();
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
