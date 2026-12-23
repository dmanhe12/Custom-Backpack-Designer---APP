// Run flutter test tools/stickers/render_test.dart before rebuilding the viewers.
import 'dart:io';
import 'dart:ui' as ui;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Render the five sticker decals from the supplied photos', () async {
    for (var id = 0; id < 5; id++) {
      final codec = await ui.instantiateImageCodec(
        await File('tools/stickers/$id.png').readAsBytes(),
      );
      final image = (await codec.getNextFrame()).image;
      final w = image.width, h = image.height;
      final pixels = (await image.toByteData())!.buffer.asUint8List();
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      final path = ui.Path();
      if (id == 0) {
        path.moveTo(161, 616);
        path.cubicTo(76, 488, 163, 362, 235, 345);
        path.cubicTo(237, 269, 284, 314, 301, 269);
        path.cubicTo(359, 186, 412, 292, 459, 271);
        path.cubicTo(548, 240, 527, 337, 592, 349);
        path.cubicTo(950, 233, 1190, 564, 1061, 786);
        path.cubicTo(980, 921, 838, 967, 720, 915);
        path.cubicTo(615, 949, 356, 959, 220, 881);
        path.quadraticBezierTo(96, 819, 161, 616);
        path.close();
      } else {
        // Clip only the connected outer backdrop, preserving white embroidery.
        final seen = Uint8List(w * h);
        final stack = <int>[0];
        while (stack.isNotEmpty) {
          final i = stack.removeLast();
          if (seen[i] != 0) continue;
          seen[i] = 1;
          final j = i * 4, threshold = id == 3 ? 239 : 226;
          if (pixels[j + 3] > 0 &&
              (pixels[j] < threshold ||
                  pixels[j + 1] < threshold ||
                  pixels[j + 2] < threshold))
            continue;
          seen[i] = 2;
          if (i % w > 0) stack.add(i - 1);
          if (i % w < w - 1) stack.add(i + 1);
          if (i >= w) stack.add(i - w);
          if (i < w * (h - 1)) stack.add(i + w);
        }
        for (int y = 0; y < h; y++) {
          int start = -1;
          for (int x = 0; x <= w; x++) {
            final keep = x < w && seen[y * w + x] != 2;
            if (keep && start < 0) start = x;
            if (!keep && start >= 0) {
              path.addRect(
                ui.Rect.fromLTRB(
                  start.toDouble(),
                  y.toDouble(),
                  x.toDouble(),
                  y + 1.0,
                ),
              );
              start = -1;
            }
          }
        }
      }
      final bounds = path.getBounds();
      final scale = 312 / bounds.longestSide;
      canvas.translate(160, 160);
      canvas.scale(scale);
      canvas.translate(-bounds.center.dx, -bounds.center.dy);
      canvas.clipPath(path, doAntiAlias: id == 0);
      canvas.drawImage(
        image,
        ui.Offset.zero,
        ui.Paint()..filterQuality = ui.FilterQuality.high,
      );
      final pic = rec.endRecording();
      final decal = await pic.toImage(320, 320);
      final bytes = await decal.toByteData(format: ui.ImageByteFormat.png);
      await File('assets/laptop/sticker$id.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
      codec.dispose();
      pic.dispose();
      decal.dispose();
    }
  });
}
