import 'dart:io';
import 'dart:ui' as ui;

import 'package:custom_backpack_designer/design.dart';
import 'package:custom_backpack_designer/laptop_preview.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Mini seams at oblique angles and pocket sizes', (tester) async {
    await tester.runAsync(() async {
      const dir = String.fromEnvironment('SHOTS');
      var i = 0;
      for (final (angle, pitch, fp) in [
        (-.22, -.55, 1.0),
        (0.0, -.55, 1.0),
        (-.72, .25, 1.0),
        (.42, -.55, .75),
        (-.55, -.48, 1.25),
        (2.6, -.48, 1.0),
        (-1.25, -.42, 1.0),
        (0.0, 0.0, 1.0),
      ]) {
        final d = Design(
          'Mini',
          color: 'Navy',
          accentColor: 'Cát',
          strapColor: 'Nâu da',
          frontPocketScale: fp,
          strapWidthScale: fp,
        );
        final painter = await LaptopPreview.painterFor(d, angle, pitch: pitch);
        final recorder = ui.PictureRecorder();
        painter.paint(ui.Canvas(recorder), const ui.Size.square(800));
        final picture = recorder.endRecording();
        final image = await picture.toImage(800, 800);
        final pixels = (await image.toByteData())!;
        for (var x = 300; x < 500; x++) {
          expect(pixels.getUint8(4 * (400 * 800 + x) + 3), 255);
        }
        if (i == 0) {
          // Looking up at the base, each column should cross the tan/navy
          // boundary exactly once, without islands of either fabric.
          for (var x = 245; x < 525; x++) {
            var navy = false;
            for (var y = 520; y < 610; y++) {
              final p = 4 * (y * 800 + x);
              final blue = pixels.getUint8(p + 2) > pixels.getUint8(p);
              if (pixels.getUint8(p + 3) != 255 ||
                  (navy && !blue) ||
                  (y == 520 && blue)) {
                fail('Broken seam at $x, $y');
              }
              navy = blue;
            }
            expect(navy, isTrue);
          }
        }
        if (dir.isNotEmpty) {
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$dir/seam$i.png').writeAsBytesSync(png!.buffer.asUint8List());
        }
        image.dispose();
        picture.dispose();
        i++;
      }
    });
  });
}
