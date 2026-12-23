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
  test('Every pocket has a physical and proportional minimum', () {
    for (final liters in [12, 18, 24]) {
      final guide = PocketGuide(liters);
      for (int t = 0; t < 6; t++) {
        final size = guide.enforce(t, Size.zero);
        expect(size.width, greaterThanOrEqualTo(.25));
        expect(size.height, greaterThanOrEqualTo(.25));
        expect(guide.label(t, size), isNot(contains('Chưa đủ')));
      }
      for (final p in defaultInterior) {
        final safe = guide.normalize(p);
        expect(safe.rect.width, closeTo(p.rect.width, .00001));
        expect(safe.rect.height, closeTo(p.rect.height, .00001));
      }
    }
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
    expect(find.textContaining('Laptop 16'), findsOneWidget);
    final a = find.byKey(const ValueKey('slot-0'));
    final pens = find.byKey(const ValueKey('slot-4'));
    final phone = find.byKey(const ValueKey('slot-5'));
    await tester.drag(pens, tester.getCenter(phone) - tester.getCenter(pens));
    await tester.pumpAndSettle();
    expect(d.interior[4].rect.top, closeTo(.5, .001));
    await tester.tap(find.byTooltip('Hoàn tác'));
    await tester.pumpAndSettle();
    await tester.tap(a);
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const ValueKey('resize')),
      const Offset(-125, -165),
    );
    await tester.pumpAndSettle();
    expect(draft!.interior.first.rect.width, closeTo(22 / 33, .001));
    expect(d.interior.first.rect.height, closeTo(31 / 46, .001));
    expect(find.textContaining('Laptop 13'), findsOneWidget);
    await tester.drag(a, tester.getCenter(phone) - tester.getCenter(a));
    await tester.pumpAndSettle();
    expect(find.text('Ngăn không vừa'), findsOneWidget);
    await tester.tap(find.text('Giữ nguyên'));
    await tester.pumpAndSettle();
    expect(d.interior.first.side, 0);
    await tester.tap(phone);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ngăn laptop').last);
    await tester.pumpAndSettle();
    expect(find.text('Ngăn không vừa'), findsOneWidget);
    await tester.tap(find.text('Giữ nguyên'));
    await tester.pumpAndSettle();
    expect(d.interior[5].type, 5);
    await tester.tap(a);
    await tester.pumpAndSettle();
    expect(d.copy().sameConfig(d), true);
    expect(d.total, before.total);
    await tester.tap(find.byKey(const ValueKey('delete-pocket')));
    await tester.pumpAndSettle();
    expect(d.interior.length, 5);
    final sample = find.byKey(const ValueKey('catalog-2'));
    await tester.drag(sample, left.center - tester.getCenter(sample));
    await tester.pumpAndSettle();
    expect(d.interior.length, 6);
    expect(d.interior.last.type, 2);
    expect(d.interior.last.side, 0);
    await tester.tap(find.byTooltip('Hoàn tác'));
    await tester.pumpAndSettle();
    expect(d.interior.length, 5);
    await tester.tap(find.text('Bên ngoài'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('designer-stage')), findsOneWidget);
  });
}
