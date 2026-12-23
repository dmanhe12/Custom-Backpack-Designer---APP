import 'package:custom_backpack_designer/design.dart';
import 'package:custom_backpack_designer/editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('Older designs get a safe layout', () {
    final map = Design('Laptop').toJson()..remove('interior');
    expect(Design.fromJson(map).interior, defaultInterior);
    expect(readInterior([0, -1, 2, 3]).map((p) => p.type), [0, 2, 3]);
  });
  testWidgets('Edit and move pockets without changing exterior price', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final d = Design('Laptop');
    final before = d.copy();
    Design? draft;
    await tester.pumpWidget(
      MaterialApp(
        home: Designer(
          d,
          onDraft: (v) => draft = v.copy(),
          onSave: (_) {},
          onCart: (_) {},
          onChooseModel: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bên trong'));
    await tester.pumpAndSettle();
    final left = tester.getRect(find.byKey(const ValueKey('lining-0')));
    final right = tester.getRect(find.byKey(const ValueKey('lining-1')));
    expect(right.left - left.right, greaterThan(20));
    expect(left.height, greaterThan(left.width));
    expect(left.top, right.top);
    for (int i = 0; i < d.interior.length; i++) {
      final box = tester.getRect(find.byKey(ValueKey('slot-$i')));
      final panel = d.interior[i].side == 0 ? left : right;
      expect(
        panel.contains(box.topLeft) && panel.contains(box.bottomRight),
        isTrue,
      );
    }
    await tester.tap(find.text('Túi lưới'));
    await tester.pumpAndSettle();

    expect(d.interior.first.type, 2);
    final pens = find.byKey(const ValueKey('slot-4'));
    final phone = find.byKey(const ValueKey('slot-5'));
    final oldPhone = d.interior[5].rect;
    await tester.drag(pens, tester.getCenter(phone) - tester.getCenter(pens));
    await tester.pumpAndSettle();
    expect(d.interior[4].rect.left, closeTo(oldPhone.left, .001));
    expect(d.interior[5].rect.left, closeTo(.01, .001));
    await tester.tap(find.byTooltip('Hoàn tác'));
    await tester.pumpAndSettle();
    expect(d.interior[5].rect, oldPhone);
    final a = find.byKey(const ValueKey('slot-0'));
    await tester.drag(a, const Offset(165, 45));
    await tester.pumpAndSettle();
    expect(find.text('Ngăn không vừa'), findsOneWidget);
    await tester.tap(find.text('Giữ nguyên'));
    await tester.pumpAndSettle();
    expect(d.interior.first.side, 0);
    await tester.drag(a, const Offset(165, 45));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thu nhỏ và đổi chỗ'));
    await tester.pumpAndSettle();
    expect(draft!.interior.first.side, 1);
    expect(d.interior[6].side, 0);
    expect(d.interior[6].rect.height, .30);
    final width = d.interior.first.rect.width;
    await tester.drag(
      find.byKey(const ValueKey('resize')),
      const Offset(-48, 24),
    );
    await tester.pumpAndSettle();
    expect(d.interior.first.rect.width, lessThan(width));
    expect(d.copy().sameConfig(d), true);
    expect(d.sameConfig(before), false);
    expect(d.total, before.total);
    await tester.tap(find.text('Bỏ ngăn'));
    await tester.pumpAndSettle();
    expect(d.interior.length, 6);
    await tester.tap(find.text('Túi lưới'));
    await tester.pumpAndSettle();
    if (find.text('Dùng chỗ trống').evaluate().isNotEmpty) {
      await tester.tap(find.text('Dùng chỗ trống'));
      await tester.pumpAndSettle();
    }
    expect(d.interior.length, 7);
    await tester.tap(find.byTooltip('Hoàn tác'));
    await tester.pumpAndSettle();
    expect(d.interior.length, 6);
    await tester.tap(find.text('Bên ngoài'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('designer-stage')), findsOneWidget);
  });
}
