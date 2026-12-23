import 'dart:convert';

import 'package:custom_backpack_designer/design.dart';
import 'package:custom_backpack_designer/studio_preview.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Old pocket settings remain intact until changed independently', () {
    final d = Design.fromJson({
      'model': 'Rolltop',
      'accentColor': 'Cát',
      'sidePocketScale': 1.15,
    });
    expect(d.leftScale, 1.15);
    expect(d.rightColor, 'Cát');
    expect(d.frontShift, 0);
  });
  test(
    'Independent pockets and front position survive editing and restoring',
    () {
      final d = Design(
        'Rolltop',
        pocket: 'Túi khóa kéo',
        leftPocket: 'Túi lưới',
        leftTint: 'Cát',
        rightTint: 'Đồng bộ',
        leftPocketScale: .85,
        rightPocketScale: 1.25,
        frontPosition: 'Trên',
        swapSides: true,
      );
      final restored = Design.fromJson(jsonDecode(jsonEncode(d.toJson())));
      expect(restored.sameConfig(d), isTrue);
      expect(restored.sideSummary(false), contains('85%'));
      expect(restored.sideSummary(true), contains('125%'));
      final data = jsonDecode(StudioPreview.encode(restored, 0, 0))['design'];
      expect(data['frontShift'], 1);
      expect(data['leftScale'], .85);
      expect(data['rightScale'], 1.25);
      expect(data['leftRGB'], isNot(data['rightRGB']));
    },
  );
}
