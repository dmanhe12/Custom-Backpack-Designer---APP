import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'design.dart';
import 'preview.dart';
import 'studio_native.dart' if (dart.library.js_interop) 'studio_web.dart';

export 'studio_native.dart'
    if (dart.library.js_interop) 'studio_web.dart'
    show StudioSurfaceState;

class StudioPreview extends StatelessWidget {
  const StudioPreview(
    this.design,
    this.angle, {
    required this.pitch,
    this.surfaceKey,
    super.key,
  });
  final GlobalKey<StudioSurfaceState>? surfaceKey;
  final Design design;
  final double angle, pitch;

  static String encode(Design d, double angle, double pitch) {
    final body = d.product.colorByName(d.color).color;
    final synced = d.schoolAsset != null
        ? body
        : Color.lerp(body, Colors.black, .35)!;
    int rgb(Color c) => c.toARGB32() & 0xffffff;
    final ink = rgb(monogramColorByName(d.monogramColor).color);
    int tint(String name) =>
        rgb(name == 'Đồng bộ' ? synced : accentColorByName(name).color);
    final options = d.toJson()
      ..remove('name')
      ..remove('id');
    return jsonEncode({
      'angle': angle,
      'pitch': pitch,
      'design': {
        ...options,
        if (d.customFabric) 'fabricKey': '${d.material}:${d.pattern}',
        if (d.pattern != null) 'pattern': d.pattern,
        'sizeScale': d.effectiveScale,
        'frontShift': d.frontShift,
        'leftRGB': tint(d.leftColor),
        'rightRGB': tint(d.rightColor),
        'leftScale': d.leftScale,
        'rightScale': d.rightScale,
        'body': rgb(body),
        'accent': rgb(
          d.accentColor == 'Đồng bộ'
              ? synced
              : accentColorByName(d.accentColor).color,
        ),
        'straps': rgb(
          d.strapColor == 'Đồng bộ'
              ? synced
              : strapColorByName(d.strapColor).color,
        ),
        'metal': rgb(zipperByName(d.zipper).color),
        'ink': '#${ink.toRadixString(16).padLeft(6, "0")}',
        'symbol': stickerByName(d.sticker).symbol,
      },
    });
  }

  @override
  Widget build(BuildContext context) {
    final fallback = BagPreview(design, angle, pitch: pitch);
    if (!design.hasStudio) return fallback;
    return IgnorePointer(
      child: StudioSurface(
        encode(design, angle, pitch),
        fallback,
        key: surfaceKey ?? ValueKey(design.model),
        asset: design.model == 'Rolltop'
            ? 'Rolltop'
            : design.schoolAsset ?? 'index',
      ),
    );
  }
}
