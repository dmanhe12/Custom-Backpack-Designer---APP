import 'dart:convert';
import 'dart:ui' as ui;

import 'canvas_weave.dart';

// Only transfer pixels when the finish changes, never on orbit frames.
class StudioFabric {
  String? _sent;
  Future<String> prepare(String payload) async {
    final data = jsonDecode(payload) as Map<String, dynamic>;
    final design = data['design'] as Map<String, dynamic>;
    final key = design['fabricKey'] as String?;
    if (key == _sent) return payload;
    if (key != null) {
      final material = design['material'] as String;
      Future<String> encodeTile(String? pattern) async {
        final tile = await bagTexture(material, pattern);
        final png = await tile!.toByteData(format: ui.ImageByteFormat.png);
        return base64Encode(
          png!.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
        );
      }

      data['fabricPng'] = await encodeTile(design['pattern']);
      if (design['pattern'] != null &&
          (material == 'Da lộn' || material == 'Nhung tăm')) {
        data['plainPng'] = await encodeTile(null);
      }
    }
    _sent = key;
    return jsonEncode(data);
  }
}
