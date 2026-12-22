import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:custom_backpack_designer/canvas_weave.dart';
import 'package:custom_backpack_designer/design.dart';
import 'package:custom_backpack_designer/laptop_preview.dart';
import 'package:custom_backpack_designer/preview.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Canvas renders in both colors across the catalog', (
    tester,
  ) async {
    await tester.runAsync(() async {
      const dir = String.fromEnvironment('SHOTS');
      for (final product in catalogProducts) {
        final hashes = <int>{};
        for (final color in ['Kem', 'Navy']) {
          final design = Design(product.id, color: color);
          final painter = design.sport || design.laptop
              ? await LaptopPreview.painterFor(design, -.55)
              : BagPainter(design, -.55);
          final recorder = ui.PictureRecorder();
          painter.paint(ui.Canvas(recorder), const ui.Size.square(520));
          final picture = recorder.endRecording();
          final image = await picture.toImage(520, 520);
          final png = (await image.toByteData(format: ui.ImageByteFormat.png))!
              .buffer
              .asUint8List();
          hashes.add(Object.hashAll(png));
          if (dir.isNotEmpty) {
            File('$dir/${product.id}-$color.png').writeAsBytesSync(png);
          }
          image.dispose();
          picture.dispose();
        }
        expect(hashes.length, 2, reason: product.id);
      }
    });
  });

  testWidgets('Canvas tile for the offline Laptop viewer', (tester) async {
    await tester.runAsync(() async {
      final tile = makeCanvasTile();
      final bytes = (await tile.toByteData(format: ui.ImageByteFormat.png))!
          .buffer
          .asUint8List();
      tile.dispose();
      final file = File('tools/laptop/canvas.png');
      if (const bool.fromEnvironment('EXPORT_CANVAS')) {
        file.writeAsBytesSync(bytes);
        return;
      }
      final viewer = File('assets/laptop/index.html').readAsStringSync();
      expect(viewer.contains(base64Encode(file.readAsBytesSync())), isTrue);
    });
  });
}
