import 'dart:io';
import 'dart:ui' as ui;

import 'package:custom_backpack_designer/design.dart';
import 'package:custom_backpack_designer/laptop_preview.dart';
import 'package:flutter_test/flutter_test.dart';

Future<List<int>> render(Design d, {bool capture = false}) async {
  final painter = await LaptopPreview.painterFor(d, 0);
  final recorder = ui.PictureRecorder();
  painter.paint(ui.Canvas(recorder), const ui.Size.square(400));
  final picture = recorder.endRecording();
  final image = await picture.toImage(400, 400);
  const path = String.fromEnvironment('TRIM_SHOTS');
  if (capture && path.isNotEmpty) {
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$path/trim-${d.model}.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
  }
  final data = await image.toByteData();
  picture.dispose();
  image.dispose();
  return data!.buffer.asUint32List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Front closures and pulls respond separately to strap and metal choices',
    () async {
      for (final model in [
        'Rolltop',
        'Sunbeam Adventure',
        'Rolltop Wide',
        'Urban Patchwork',
        'Cầu lông',
        schoolModel,
      ]) {
        final d = Design(
          model,
          color: 'Cát',
          accentColor: 'Kem',
          strapColor: 'Nâu da',
          zipper: 'Bạc',
        );
        final base = await render(d, capture: true);
        final hardware = await render(d.copy()..zipper = 'Đen');
        final strap = await render(d.copy()..strapColor = 'Đen');
        int metal = 0, webbing = 0, center = 0;
        for (int i = 0; i < base.length; i++) {
          if (base[i] != hardware[i]) metal++;
          if (base[i] != strap[i]) {
            webbing++;
            if ((i % 400 - 200).abs() < 10 &&
                i ~/ 400 > 108 &&
                i ~/ 400 < 207) {
              center++;
            }
          }
        }
        expect(metal, greaterThan(20), reason: model);
        expect(webbing, greaterThan(50), reason: model);
        if (model == 'Rolltop' || model == 'Sunbeam Adventure') {
          expect(center, greaterThan(300), reason: model);
        }
      }
    },
  );
}
