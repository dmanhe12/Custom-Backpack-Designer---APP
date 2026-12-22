import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

// Plain canvas has continuous warp and weft with alternating overpasses.
// Vary the yarn widths and loose fibers without baking a dye color into them.
ui.Image makeCanvasTile({bool thumbnail = false}) {
  const threads = 18;
  const pitch = 12;
  const size = threads * pitch;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawColor(const Color(0xffc5c5c5), BlendMode.src);
  final yarn = Paint()
    ..shader = ui.Gradient.linear(
      const Offset(-5.8, 0),
      const Offset(5.8, 0),
      const [
        Color(0xffcacaca),
        Color(0xffe2e2e2),
        Colors.white,
        Color(0xffeeeeee),
        Color(0xffc5c5c5),
        Color(0xffbfbfbf),
      ],
      const [0, .12, .32, .62, .87, 1],
    );
  final fiber = Paint()..strokeCap = StrokeCap.round;
  final crossing = RRect.fromRectAndRadius(
    const Rect.fromLTWH(-5.8, -7.1, 11.6, 14.2),
    const Radius.circular(3.8),
  );
  // Use the same jitter for opposite tile edges so the repeat stays seamless.
  final rng = math.Random(72);
  final jitter = List.generate(threads * threads, (_) => rng.nextDouble() - .5);
  for (var row = -1; row <= threads; row++) {
    for (var col = -1; col <= threads; col++) {
      final i = (row % threads) * threads + col % threads;
      final j = jitter[i], t = jitter[(i + 37) % jitter.length];
      canvas.save();
      canvas.translate((col + .5) * pitch + j, (row + .5) * pitch + t);
      canvas.rotate(((row + col).isOdd ? math.pi / 2 : 0) + .22 * t);
      canvas.scale(1 + .16 * j, 1 + .1 * t);
      canvas.drawRRect(crossing, yarn);
      for (var n = -1; n <= 1; n++) {
        final x = n * 3 + j;
        fiber.color = n == 0
            ? const Color(0x16ffffff)
            : const Color(0x13000000);
        fiber.strokeWidth = 1 + t;
        canvas.drawLine(Offset(x - .6, -5), Offset(x + .6, 5), fiber);
      }
      canvas.restore();
    }
  }
  // Fade fine threads in small previews to avoid moire.
  if (thumbnail) canvas.drawColor(const Color(0xc0ffffff), BlendMode.srcOver);

  // White texel for buckles and other non-fabric pieces.
  canvas.drawRect(
    const Rect.fromLTWH(5, 5, 1, 1),
    Paint()..color = Colors.white,
  );
  final picture = recorder.endRecording();
  final image = picture.toImageSync(size, size);
  picture.dispose();
  return image;
}

final _full = _shader(false);
final _small = _shader(true);

ui.ImageShader canvasWeave(double height) => height < 320 ? _small : _full;

ui.ImageShader _shader(bool thumbnail) {
  final image = makeCanvasTile(thumbnail: thumbnail);
  final shader = ui.ImageShader(
    image,
    TileMode.repeated,
    TileMode.repeated,
    Matrix4.identity().storage,
    filterQuality: FilterQuality.medium,
  );
  image.dispose();
  return shader;
}
