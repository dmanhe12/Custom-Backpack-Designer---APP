import 'package:custom_backpack_designer/design.dart';
import 'package:custom_backpack_designer/editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final model in [schoolModel, 'Mini', 'Campus']) {
    testWidgets('$model stays pinned while options scroll', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: Designer(
            Design(model),
            onDraft: (_) {},
            onSave: (_) {},
            onCart: (_) {},
            onChooseModel: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      final stage = find.byKey(const ValueKey('designer-stage'));
      final options = find.byKey(const ValueKey('designer-options'));
      expect(find.text('Chọn dáng balo'), findsNothing);
      final download = tester.getCenter(find.text('Tải ảnh 4 mặt'));
      final zoom = tester.getCenter(find.byTooltip('Phóng to 3D'));
      expect(download.dy, closeTo(zoom.dy, 2));
      expect(download.dx, greaterThan(zoom.dx));
      final views = [
        'Mặt trước',
        'Góc 3/4',
        'Hông phải',
        'Hông trái',
        'Mặt sau',
      ];
      final positions = views.map(
        (title) => tester.getCenter(find.widgetWithText(OutlinedButton, title)),
      );
      expect(positions.map((p) => p.dy).toSet(), hasLength(1));
      expect(positions.first.dy, greaterThan(download.dy));
      final before = tester.getRect(stage);
      final scroll = tester.state<ScrollableState>(
        find.descendant(of: options, matching: find.byType(Scrollable)).first,
      );
      await tester.drag(options, const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(scroll.position.pixels, greaterThan(0));
      expect(tester.getRect(stage), before);
      scroll.position.jumpTo(scroll.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(tester.getRect(stage), before);
      expect(tester.takeException(), isNull);
    });
  }
}
