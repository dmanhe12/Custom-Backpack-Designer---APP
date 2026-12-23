import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;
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

// One decoded tile per finish shared by catalog, studio and exports.
final _tiles = <String, Future<ui.Image>>{};
Future<ui.Image?> bagTexture(String material, [String? pattern]) {
  if (pattern != null || material == 'Nhung tăm' || material == 'Da lộn') {
    return _tiles.putIfAbsent(
      '$pattern:$material',
      () => _fabric(material, pattern),
    );
  }
  if (material == "Canvas") return _noTile;
  final key = switch (material) {
    'Da PU' => 'pu',
    _ => 'coat',
  };
  return _source(key);
}

Future<ui.Image> _source(String key) => _tiles.putIfAbsent(key, () async {
  final bytes = await rootBundle.load('assets/textures/$key.png');
  final codec = await ui.instantiateImageCodec(
    bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
  );
  try {
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
});

// Sample complete repeats from the supplied swatches in fabric space.
// Keep the ribs neutral so the selected dye or print supplies all the color.
Future<ui.Image> _fabric(String material, String? pattern) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  const size = 512;
  canvas.drawColor(Colors.white, BlendMode.src);
  void repeat(ui.Image source, Rect crop, int across, Paint paint) {
    final w = size / across, h = w * crop.height / crop.width;
    for (var row = 0; row * h < size; row++) {
      for (var col = 0; col < across; col++) {
        canvas.drawImageRect(
          source,
          crop,
          Rect.fromLTWH(col * w, row * h, w, h),
          paint,
        );
      }
    }
  }

  if (pattern != null) {
    final (crop, count) = switch (pattern) {
      'dots' => (const Rect.fromLTWH(110, 54, 778, 515), 3),
      'forest' => (const Rect.fromLTWH(38, 6, 204, 206), 3),
      'denim' => (const Rect.fromLTWH(41, 135, 480, 480), 2),
      'gingham' => (const Rect.fromLTWH(105, 94, 862, 862), 2),
      'camo' => (const Rect.fromLTWH(0, 0, 612, 612), 1),
      'stripes' => (const Rect.fromLTWH(36, 100, 644, 644), 1),
      _ => throw ArgumentError.value(pattern),
    };
    repeat(
      await _source(pattern),
      crop,
      count,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }
  final ribbed = material == 'Nhung tăm';
  final suede = material == 'Da lộn';
  final surface = await _source(switch (material) {
    'Da lộn' => 'suede',
    'Nhung tăm' => 'corduroy',
    'Canvas' => 'canvas',
    'Da PU' => 'pu',
    _ => 'coat',
  });
  final paint = Paint()
    ..blendMode = BlendMode.modulate
    ..filterQuality = FilterQuality.medium;
  if (suede) {
    // Retain nap contrast without tinting dyes or prints brown.
    paint.colorFilter = const ColorFilter.matrix([
      .34,
      1.05,
      .11,
      0,
      80,
      .34,
      1.05,
      .11,
      0,
      80,
      .34,
      1.05,
      .11,
      0,
      80,
      0,
      0,
      0,
      1,
      0,
    ]);
  } else if (ribbed) {
    paint.colorFilter = const ColorFilter.matrix([
      .29,
      .96,
      .1,
      0,
      65,
      .29,
      .96,
      .1,
      0,
      65,
      .29,
      .96,
      .1,
      0,
      65,
      0,
      0,
      0,
      1,
      0,
    ]);
  }
  repeat(
    surface,
    ribbed
        ? const Rect.fromLTWH(0, 180, 736, 736)
        : Rect.fromLTWH(
            0,
            0,
            surface.width.toDouble(),
            surface.height.toDouble(),
          ),
    ribbed || suede ? 1 : 4,
    paint,
  );
  final picture = recorder.endRecording();
  final tile = await picture.toImage(size, size);
  picture.dispose();
  return tile;
}

final _noTile = Future<ui.Image?>.value();
final _finishes = <ui.Image, ui.ImageShader>{};
ui.ImageShader finishShader(ui.Image tile, {bool mirrored = false}) =>
    _finishes.putIfAbsent(tile, () {
      // Solid white sample for hardware, matching the Canvas UV convention.
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawImage(tile, Offset.zero, Paint());
      canvas.drawRect(
        const Rect.fromLTWH(5, 5, 1, 1),
        Paint()..color = Colors.white,
      );
      final picture = recorder.endRecording();
      final image = picture.toImageSync(tile.width, tile.height);
      picture.dispose();
      final shader = ui.ImageShader(
        image,
        mirrored ? TileMode.mirror : TileMode.repeated,
        mirrored ? TileMode.mirror : TileMode.repeated,
        Matrix4.identity().storage,
        filterQuality: FilterQuality.medium,
      );
      image.dispose();
      return shader;
    });
