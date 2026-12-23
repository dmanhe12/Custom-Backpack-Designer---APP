import 'dart:io';
import 'dart:ui' as ui;

import 'package:custom_backpack_designer/design.dart';
import 'package:custom_backpack_designer/laptop_preview.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Cases stay on the chosen half of each backpack after saving', () async {
    const dir = String.fromEnvironment('SHOTS');
    for (final product in catalogProducts) {
      final d = Design(product.id, color: 'Navy', accentColor: 'Cát');
      Future<List<int>> render(String slot) async {
        final changed = d.copy()..casePosition = slot;
        final restored = Design.fromJson(changed.toJson());
        expect(restored.casePosition, slot);
        expect(d.sameConfig(restored), slot == 'Không gắn');
        final painter = await LaptopPreview.painterFor(restored, 0);
        final recorder = ui.PictureRecorder();
        painter.paint(ui.Canvas(recorder), const ui.Size.square(320));
        final picture = recorder.endRecording();
        final image = await picture.toImage(320, 320);
        if (dir.isNotEmpty) {
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$dir/${product.id}-$slot.png')
              .writeAsBytesSync(png!.buffer.asUint8List());
        }
        final pixels = await image.toByteData();
        image.dispose();
        picture.dispose();
        return pixels!.buffer.asUint32List();
      }

      final plain = await render('Không gắn');
      for (final slot in ['Trên', 'Dưới']) {
        final pixels = await render(slot);
        var count = 0, rows = 0;
        for (var i = 0; i < pixels.length; i++) {
          if (pixels[i] != plain[i]) {
            count++;
            rows += i ~/ 320;
          }
        }
        expect(count, greaterThan(1000), reason: '${product.id} $slot');
        expect(
          rows / count,
          slot == 'Trên' ? lessThan(160) : greaterThan(160),
          reason: product.id,
        );
      }
    }
  });
}
