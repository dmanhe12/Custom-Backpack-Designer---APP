import 'package:custom_backpack_designer/design.dart';
import 'package:custom_backpack_designer/editor.dart';
import 'package:custom_backpack_designer/share_helper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('Balo Mini restores only the supported pocket, without a bottle', () {
    final saved = Design('Mini').toJson()
      ..['pocket'] = 'Túi bình nước'
      ..['leftPocket'] = 'Cổng sạc USB'
      ..['waterBottle'] = true
      ..['swapSides'] = true;
    final mini = Design.fromJson(saved);
    expect(mini.total, 350000);
    expect(mini.swapSides, isFalse);
    expect(mini.leftPocket, 'Không gắn');
    expect(mini.waterBottle, isFalse);
    expect(mini.product.supportedLeftPockets, isEmpty);
    expect(mini.product.supportedPockets, hasLength(2));
    expect(formatDesignSummary(mini), contains('Túi hông: Có'));
    expect(formatDesignSummary(mini), isNot(contains('bình nước')));
    saved['pocket'] = 'Túi khóa kéo';
    expect(Design.fromJson(saved).total, 310000);
  });

  testWidgets('Balo Mini starts without a side pocket and toggles its price', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(1200, 1600);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    var draft = Design('Mini');
    await t.pumpWidget(
      MaterialApp(
        home: Designer(
          draft,
          onDraft: (value) => draft = value,
          onCart: (_) {},
          onSave: (_) {},
          onChooseModel: () {},
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Túi hông'), findsOneWidget);
    expect(find.text('Túi bình nước'), findsNothing);
    expect(find.text('Túi khóa kéo'), findsNothing);
    expect(find.text('Túi & cổng hông trái'), findsNothing);
    expect(draft.total, 310000);
    for (final label in ['Có', 'Không']) {
      if (label == 'Có') {
        await t.tap(find.text('Túi hông'));
        await t.pumpAndSettle();
      }
      final menu = find.text('Gắn túi hông');
      await t.ensureVisible(menu);
      await t.tap(menu);
      await t.pumpAndSettle();
      final option = find.byKey(ValueKey(label));
      expect(option.hitTestable(), findsOneWidget);
      await t.tap(option);
      await t.pumpAndSettle();
      expect(draft.pocketChoice, label);
      expect(option, findsNothing);
      expect(draft.total, label == 'Có' ? 350000 : 310000);
    }
  });
}
