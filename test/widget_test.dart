import 'package:custom_backpack_designer/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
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
      await tap('Túi bình nước');
      await tap('Túi khóa kéo');
      await tap('Thay túi');
      expect(find.text('450.000 đ'), findsOneWidget);
      await restart();
      await tap('Tiếp tục');
      expect(find.text('450.000 đ'), findsOneWidget);
      await tap('Lưu thiết kế');
      await tap('Lưu');
      await tap('Cửa hàng');
      await tester.tap(find.text('Tự thiết kế').last);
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
