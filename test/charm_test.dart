import 'package:custom_backpack_designer/design.dart';
import 'package:custom_backpack_designer/charm_mesh.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('All four charms survive saving and use one accessory charge', () {
    final legacy = Design.fromJson({'model': 'Rolltop', 'charm': true});
    expect(legacy.charmId, 0);
    expect(charmNames.length, 4);
    final base = calculatePrice(Design('Rolltop')).totalPrice;
    for (int i = 0; i < 4; i++) {
      final mesh = CharmMesh(i);
      expect(mesh.indices.every((v) => v < mesh.colors.length), true);
      for (final pos in ['Trái', 'Phải', 'Đỉnh']) {
        final d = Design('Rolltop', charm: true, charmId: i, charmPos: pos);
        final saved = d.copy();
        expect(saved.sameConfig(d), true);
        expect(saved.accessorySummary, contains(charmNames[i]));
        expect(calculatePrice(saved).totalPrice, base + 25000);
      }
    }
  });
}
