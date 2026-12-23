import 'dart:convert';

import 'package:custom_backpack_designer/design.dart';
import 'package:custom_backpack_designer/studio_preview.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
