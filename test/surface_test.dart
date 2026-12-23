import 'package:custom_backpack_designer/laptop_preview.dart';

import 'dart:ui' as ui;

import 'package:custom_backpack_designer/design.dart';
import 'package:custom_backpack_designer/preview.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Fabric tiles render on each Flutter model at two rotations', () async {
    for (final material in ['Chống nước', 'Da PU']) {
      final tile = await bagTexture(material);
      for (final id in ['Campus', 'Mini', 'Metro', 'Trail', 'Rolltop']) {
        final design = Design(id, material: material, pocket: 'Túi khóa kéo');
        for (final angle in [0.0, -1.1]) {
          Future<List<int>> render(ui.Image? fabric) async {
            final recorder = ui.PictureRecorder();
            (await LaptopPreview.painterFor(
              design.copy()..material = fabric == null ? 'Canvas' : material,
              angle,
            )).paint(ui.Canvas(recorder), const ui.Size(200, 240));
            final picture = recorder.endRecording();
            final image = await picture.toImage(200, 240);
            final bytes = await image.toByteData();
            image.dispose();
            picture.dispose();
            return bytes!.buffer.asUint8List();
          }

          final plain = await render(null);
          final textured = await render(tile);
          var changed = 0;
          for (var i = 0; i < plain.length; i += 4) {
            if (plain[i] != textured[i] ||
                plain[i + 1] != textured[i + 1] ||
                plain[i + 2] != textured[i + 2]) {
              changed++;
            }
          }
          expect(changed, greaterThan(500), reason: '$id $material $angle');
        }
      }
    }
  });
}
