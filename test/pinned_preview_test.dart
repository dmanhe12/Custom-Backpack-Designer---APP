import 'package:custom_backpack_designer/design.dart';
import 'package:custom_backpack_designer/editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final model in ['Mint Green', 'Pale Trail', 'Campus']) {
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
            onSwitchModel: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      final stage = find.byKey(const ValueKey('designer-stage'));
      final options = find.byKey(const ValueKey('designer-options'));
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
