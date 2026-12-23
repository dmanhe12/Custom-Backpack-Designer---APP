import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import 'canvas_weave.dart';
import 'catalog_data.dart';

typedef PanelImages = (ui.Image?, ui.Image?);
final _decals = <String, Future<ui.Image>>{};
final _pairs = <(String, String, String?), Future<PanelImages>>{};
Future<PanelImages> panelImages(
  String material,
  String sticker, [
  String? pattern,
]) {
  final option = stickerByName(sticker);
  return _pairs.putIfAbsent((material, option.symbol, pattern), () async {
    final tile = await bagTexture(material, pattern);
    if (option.symbol.isEmpty) return (tile, null);
    final decal = await _decals.putIfAbsent(option.asset, () async {
      final bytes = await rootBundle.load(option.asset);
      final codec = await ui.instantiateImageCodec(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
      );
      try {
        return (await codec.getNextFrame()).image;
      } finally {
        codec.dispose();
      }
    });
    return (tile, decal);
  });
}

void drawDecal(ui.Canvas canvas, ui.Image image, double size) {
  canvas.drawImageRect(
    image,
    ui.Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
    ui.Rect.fromCenter(center: ui.Offset.zero, width: size, height: size),
    ui.Paint()..filterQuality = ui.FilterQuality.medium,
  );
}
