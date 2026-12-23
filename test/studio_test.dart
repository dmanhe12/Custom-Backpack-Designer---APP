import 'dart:convert';

import 'package:custom_backpack_designer/design.dart';
import 'package:custom_backpack_designer/studio_preview.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Zipper colors survive saving and legacy finishes keep their prices',
    () {
      expect(defaultZippers.map((z) => z.name), ['Bạc', 'Đồng', 'Đen']);
      expect(defaultZippers.map((z) => z.color).toSet(), hasLength(3));
      for (final product in catalogProducts) {
        final base = Design(product.id);
        expect(base.zipper, 'Đồng');
        for (final entry in const {
          'Bạc': 'Bạc',
          'Đồng': 'Đồng',
          'Đen': 'Đen',
          'Đen mờ': 'Đen',
          'Vàng đồng': 'Đồng',
        }.entries) {
          final d = Design.fromJson({...base.toJson(), 'zipper': entry.key});
          expect(d.copy().zipper, entry.value);
          expect(d.total, base.total + (entry.value == 'Đồng' ? 0 : 15000));
          if (d.hasStudio) {
            final payload = jsonDecode(StudioPreview.encode(d, 0, 0));
            expect(
              payload['design']['metal'],
              zipperByName(entry.value).color.toARGB32() & 0xffffff,
            );
          }
        }
      }
    },
  );
  test(
    'Laptop studio keeps all configurable values after saving and reopening',
    () {
      final design = Design(
        'Laptop',
        color: 'Kem',
        accentColor: 'Gạch',
        strapColor: 'Đen',
        material: 'Da PU',
        zipperLayout: 'Đa ngăn',
        zipper: 'Bạc',
        sidePocketScale: 1.2,
        frontPocketScale: .9,
        strapWidthScale: 1.1,
        leftPocket: 'Cổng sạc USB',
        leftPocketPos: 'Giữa',
        pocket: 'Túi bình nước',
        pocketPos: 'Trên',
        waterBottle: true,
        chestStrap: true,
        backZip: true,
        charm: true,
        charmPos: 'Đỉnh',
        swapSides: true,
        reflective: true,
        sticker: 'Lucky',
        monogram: 'MINH',
      );
      final payload = jsonDecode(
        StudioPreview.encode(Design.fromJson(design.toJson()), .5, -.1),
      );
      expect(payload['angle'], .5);
      expect(payload['pitch'], -.1);
      final data = payload['design'] as Map<String, dynamic>;
      expect(Design.fromJson(data).sameConfig(design), isTrue);
      expect(data['symbol'], 'sticker4');
      expect(data['body'], isNot(data['accent']));
      expect(data['straps'], isNot(data['metal']));
      expect(data['ink'], matches(RegExp(r'^#[0-9a-f]{6}$')));
    },
  );
}
