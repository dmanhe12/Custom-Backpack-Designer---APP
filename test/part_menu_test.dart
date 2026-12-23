import 'package:custom_backpack_designer/design.dart';
import 'package:custom_backpack_designer/editor.dart';
import 'package:custom_backpack_designer/part_menu.dart';
import 'package:custom_backpack_designer/panel_images.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Choosing a charm is explicit, reversible and independent from a sticker',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 844);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.runAsync(() async {
        for (final sticker in defaultStickers.skip(1)) {
          final images = await panelImages('Canvas', sticker.name);
          expect(images.$2?.width, 320);
        }
      });
      final d = Design('Campus');
      final price = d.total;
      await t.pumpWidget(
        MaterialApp(
          home: Designer(
            d,
            onDraft: (_) {},
            onSave: (_) {},
            onCart: (_) {},
            onChooseModel: () {},
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Phụ kiện'));
      await t.pumpAndSettle();
      final list = find.byKey(const ValueKey('designer-options'));
      await t.scrollUntilVisible(
        find.text('Thêm móc khóa'),
        160,
        scrollable: find
            .descendant(of: list, matching: find.byType(Scrollable))
            .first,
        maxScrolls: 60,
      );
      await t.pumpAndSettle();
      Future<void> tap(String name) async {
        final label = find
            .descendant(of: find.byType(PartMenu), matching: find.text(name))
            .first;
        await t.ensureVisible(label);
        await t.pumpAndSettle();
        await t.tap(label);
        await t.pumpAndSettle();
      }

      await tap('Thêm móc khóa');
      for (final name in charmNames) {
        expect(find.text(name), findsOneWidget);
      }
      final cells = charmNames
          .map((name) => t.getRect(find.byKey(ValueKey(name))))
          .toList();
      expect(cells[0].top, cells[1].top);
      expect(cells[0].right, lessThan(cells[1].left));
      expect(cells[2].top, greaterThanOrEqualTo(cells[0].bottom));
      expect(d.charm, isFalse);
      expect(d.total, price);
      await tap('Thêm móc khóa');
      expect(d.charm, isFalse);
      expect(d.total, price);
      await tap('Thêm móc khóa');
      await tap('Starry Teddy');
      expect(d.charm, isTrue);
      expect(d.charmId, 2);
      expect(d.total, price + 25000);
      await tap('Móc khóa');
      await tap('Starry Clip');
      expect(d.charmId, 3);
      expect(d.total, price + 25000);
      await tap('Móc khóa');
      await tap('Tháo móc khóa');
      expect(d.charm, isFalse);
      expect(d.total, price);
      await tap('Thêm sticker');
      await tap('Cầu vồng');
      expect(d.sticker, 'Cầu vồng');
      expect(d.total, price + 20000);
      await tap('Sticker');
      await tap('Lucky');
      expect(d.sticker, 'Lucky');
      expect(d.total, price + 20000);
      await tap('Sticker');
      await tap('Không gắn');
      expect(d.total, price);
      expect(t.takeException(), isNull);
    },
  );
}
