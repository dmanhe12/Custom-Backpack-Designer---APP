import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;

import 'package:material_ui/material_ui.dart';

import 'design.dart';
import 'laptop_preview.dart';

// One decoded tile per finish shared by catalog, studio and exports.
final _tiles = <String, Future<ui.Image>>{};
Future<ui.Image> bagTexture(String material) {
  final key = switch (material) {
    'Da PU' => 'pu',
    'Chống nước' => 'coat',
    _ => 'canvas',
  };
  return _tiles.putIfAbsent(key, () async {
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
}

class BagPreview extends StatelessWidget {
  const BagPreview(this.design, this.angle, {this.pitch = 0, super.key});
  final Design design;
  final double angle;
  final double pitch;
  @override
  Widget build(BuildContext context) {
    final fallback = FutureBuilder<ui.Image>(
      future: bagTexture(design.material),
      builder: (_, snapshot) => CustomPaint(
        painter: BagPainter(
          design.copy(),
          angle,
          pitch: pitch,
          tile: snapshot.data,
        ),
        size: Size.infinite,
      ),
    );
    return design.laptop
        ? LaptopPreview(design, angle, pitch: pitch, fallback: fallback)
        : fallback;
  }
}

// Rounded 3D surfaces with depth sorting, 2-axis orbit, material sheen, and directional light.
class BagPainter extends CustomPainter {
  BagPainter(this.design, this.angle, {this.pitch = 0, this.tile});
  final ui.Image? tile;
  final Design design;
  final double angle;
  final double pitch;

  @override
  void paint(Canvas canvas, Size size) {
    final sizeScale = design.effectiveScale;
    final scale = math.min(size.height / 3.7, size.width / 3.2) * sizeScale;
    canvas.translate(size.width / 2, size.height * .52);
    canvas.scale(scale);
    canvas.drawOval(
      const Rect.fromLTWH(-1.08, 1.31, 2.16, .17),
      Paint()..color = const Color(0x210c2920),
    );

    final faces =
        <
          ({
            double depth,
            Path? path,
            Color color,
            List<Offset>? points,
            List<Offset>? uv,
          })
        >[];
    final image = tile;
    final density =
        (image?.width ?? 0) /
        switch (design.material) {
          'Da PU' => .98,
          'Chống nước' => .32,
          _ => .71,
        };
    final cs = math.cos(angle), sn = math.sin(angle);
    final tilt = 0.2 + pitch.clamp(-0.55, 0.55);
    final ct = math.cos(tilt), st = math.sin(tilt);
    final mat = materialByName(design.material);

    ({double x, double y, double z}) project(double px, double py, double pz) {
      final rx = cs * px + sn * pz;
      final rz = cs * pz - sn * px;
      return (x: rx, y: py * ct + rz * st, z: rz * ct - py * st);
    }

    void part(
      double x,
      double y,
      double z,
      double w,
      double h,
      double d,
      Color color, {
      double power = .55,
      double? specularOverride,
      bool fabric = false,
    }) {
      final spec = specularOverride ?? mat.specular;
      double signed(double a) => a.sign * math.pow(a.abs(), power).toDouble();
      final rows = List.generate(15, (i) {
        final lat = math.pi * (i / 14 - .5);
        return List.generate(33, (j) {
          final lon = 2 * math.pi * j / 32;
          final px = x + w * signed(math.cos(lat)) * signed(math.cos(lon));
          final py = y + h * signed(math.sin(lat));
          final pz = z + d * signed(math.cos(lat)) * signed(math.sin(lon));
          return project(px, py, pz);
        });
      });
      // Accumulate surface distances before projection so the weave follows rotation.
      List<double> distances(int count, Offset Function(int) at) {
        final values = List.filled(count, 0.0);
        for (var k = 1; k < count; k++) {
          values[k] = values[k - 1] + (at(k) - at(k - 1)).distance * density;
        }
        return values;
      }

      final textured = fabric && image != null;
      final u = textured
          ? distances(33, (j) {
              final t = 2 * math.pi * j / 32;
              return Offset(w * signed(math.cos(t)), d * signed(math.sin(t)));
            })
          : null;
      final v = textured
          ? distances(15, (i) {
              final t = math.pi * (i / 14 - .5);
              return Offset(d * signed(math.cos(t)), h * signed(math.sin(t)));
            })
          : null;
      for (var i = 0; i < 14; i++) {
        for (var j = 0; j < 32; j++) {
          final a = rows[i][j],
              b = rows[i + 1][j],
              c = rows[i + 1][j + 1],
              e = rows[i][j + 1];
          // Use the two diagonal vectors to retain normals at the poles.
          final dx = c.x - a.x, dy = c.y - a.y, dz = c.z - a.z;
          final ex = e.x - b.x, ey = e.y - b.y, ez = e.z - b.z;
          final nx = dy * ez - dz * ey,
              ny = dz * ex - dx * ez,
              nz = dx * ey - dy * ex;
          if (nz <= 0) continue;
          final norm = math.sqrt(nx * nx + ny * ny + nz * nz);
          final light = ((-.42 * nx - .6 * ny + .64 * nz) / norm).clamp(
            0.0,
            1.0,
          );
          var tint = Color.lerp(
            Color.lerp(Colors.black, color, .65),
            color,
            light,
          )!;
          if (spec > 0 && light > 0.5) {
            final shine = (math.pow(light, 6).toDouble() * spec).clamp(
              0.0,
              0.65,
            );
            tint = Color.lerp(tint, Colors.white, shine)!;
          }
          faces.add((
            depth: (a.z + b.z + c.z + e.z) / 4,
            points: textured
                ? [
                    Offset(a.x, a.y),
                    Offset(b.x, b.y),
                    Offset(c.x, c.y),
                    Offset(e.x, e.y),
                  ]
                : null,
            uv: u != null && v != null
                ? [
                    Offset(u[j], v[i]),
                    Offset(u[j], v[i + 1]),
                    Offset(u[j + 1], v[i + 1]),
                    Offset(u[j + 1], v[i]),
                  ]
                : null,
            path: textured
                ? null
                : (Path()
                    ..moveTo(a.x, a.y)
                    ..lineTo(b.x, b.y)
                    ..lineTo(c.x, c.y)
                    ..lineTo(e.x, e.y)
                    ..close()),
            color: tint,
          ));
        }
      }
    }

    final body = design.product.colorByName(design.color).color;
    final dark = Color.lerp(body, Colors.black, .35)!;
    final frontPocketColor = design.accentColor == 'Đồng bộ'
        ? dark
        : accentColorByName(design.accentColor).color;
    final strapColor = design.strapColor == 'Đồng bộ'
        ? dark
        : strapColorByName(design.strapColor).color;
    final zipColor = zipperByName(design.zipper).color;

    final (w, height, roundness) = switch (design.model) {
      'Mini' => (.78, .95, .8),
      'Trail' => (.76, 1.29, .58),
      'Metro' => (.98, 1.08, .34),
      'Rolltop' => (.88, 1.17, .48),
      'Laptop' => (.85, 1.23, .4),
      _ => (.91, 1.23, .72),
    };

    // Scale all attachments with the body, including the handle and side pockets.
    canvas.scale(1.0, height / 1.23);

    final fpScale = design.frontPocketScale.clamp(0.75, 1.25);
    final spScale = design.sidePocketScale.clamp(0.75, 1.30);
    final stScale = design.strapWidthScale.clamp(0.75, 1.30);

    // Shoulder straps & top handle
    for (final side in [-1, 1]) {
      part(side * .4, .04, -.53, .13 * stScale, 1.02, .14, strapColor);
      part(side * .19, -1.23, 0, .065 * stScale, .17, .07, strapColor);
    }
    part(0, -1.38, 0, .23, .065 * stScale, .07, strapColor);

    // Back chest strap (visible when rotated to back)
    if (design.chestStrap) {
      part(0, -.14, -.64, .44, .065, .04, const Color(0xff2b2e33));
      part(0, -.14, -.68, .10, .085, .03, zipColor, specularOverride: 0.45);
    }

    // Back hidden anti-theft zipper (visible when rotated to back)
    if (design.backZip) {
      part(0, .58, -.49, w * .52, .022, .02, zipColor, specularOverride: 0.6);
      part(w * .40, .63, -.51, .04, .07, .02, zipColor, specularOverride: 0.6);
    }

    // Main body
    part(0, 0, 0, w, 1.23, .48, body, power: roundness, fabric: true);

    // Top main compartment zipper
    part(0, -1.04, .18, w * .68, .022, .022, zipColor, specularOverride: 0.55);

    // Front pocket & configurable zipper positions
    final fpW = w * .72 * fpScale;
    final fpH = .44 * fpScale;
    final fpD = .18 * fpScale;
    final fpFrontZ = .42 + fpD;
    part(0, .49, .42, fpW, fpH, fpD, frontPocketColor, fabric: true);
    final layout = design.zipperLayout;
    if (layout != 'Dọc nhanh') {
      // Lower horizontal front zipper + pull tab
      part(
        0,
        .49 - fpH * .41,
        fpFrontZ - .01,
        fpW * .80,
        .023,
        .018,
        zipColor,
        specularOverride: 0.55,
      );
      part(
        fpW * .60,
        .49 - fpH * .30,
        fpFrontZ + .01,
        .042,
        .075,
        .02,
        zipColor,
        specularOverride: 0.65,
      );
    }
    if (layout == 'Hai tầng' || layout == 'Đa ngăn') {
      // Upper horizontal quick-access zipper + pull tab
      part(0, -.06, .49, w * .60, .023, .02, zipColor, specularOverride: 0.55);
      part(
        -w * .44,
        -.01,
        .51,
        .042,
        .075,
        .02,
        zipColor,
        specularOverride: 0.65,
      );
    }
    if (layout == 'Dọc nhanh' || layout == 'Đa ngăn') {
      // Vertical quick-access front zipper + pull tab
      part(
        w * .36,
        .02,
        .50,
        .024,
        .36,
        .022,
        zipColor,
        specularOverride: 0.55,
      );
      part(
        w * .36,
        -.24,
        .52,
        .045,
        .07,
        .022,
        zipColor,
        specularOverride: 0.65,
      );
    }

    // Front reflective strip
    if (design.reflective) {
      part(
        0,
        .49 + fpH * .52,
        fpFrontZ,
        fpW * .82,
        .042,
        .018,
        const Color(0xffedf2f7),
        specularOverride: 0.85,
      );
    }

    // Front leather brand / monogram patch
    part(
      .01,
      -.45,
      .48,
      .24,
      .10,
      .035,
      const Color(0xffd2b994),
      specularOverride: 0.12,
    );

    const webbing = Color(0xff423c35);
    if (design.model == 'Metro') {
      part(0, -.44, .47, w * .98, .57, .10, body, power: .34, fabric: true);
      for (final x in [-.52, .52]) {
        part(x, -.03, .57, .06, .32, .04, webbing);
      }
    } else if (design.model == 'Rolltop') {
      part(0, -1.08, 0, 1, .22, .54, frontPocketColor, fabric: true);
      part(0, -.73, .47, .075, .42, .05, webbing);
    } else if (design.model == 'Trail') {
      for (final y in [-.48, .38]) {
        part(0, y, .12, w * 1.03, .064, .48, webbing, power: .45);
      }
    } else if (design.model == 'Mini') {
      part(0, .3, .53, .58, .24, .12, frontPocketColor, fabric: true);
    }

    double sideY(String pos, {double fallback = .51}) => switch (pos) {
      'Trên' => -.24,
      'Giữa' => .16,
      _ => fallback,
    };

    final rightSign = design.swapSides ? -1.0 : 1.0;
    final leftSign = -rightSign;

    // Right-side pocket (or swapped to left)
    if (design.pocket != 'Không gắn') {
      final isZip = design.pocket == 'Túi khóa kéo';
      final spW = .21 * spScale;
      final spH = .48 * spScale;
      final spD = (isZip ? 0.34 : .23) * spScale;
      final py = sideY(design.pocketPos);
      part(
        rightSign * w,
        py,
        .02,
        spW,
        spH,
        spD,
        frontPocketColor,
        fabric: isZip,
      );
      if (isZip) {
        part(
          rightSign * (w + spW - .01),
          py - spH * .35,
          .02,
          .02,
          .025,
          spD * .72,
          zipColor,
          specularOverride: 0.55,
        );
      } else {
        part(
          rightSign * (w + .02),
          py - spH * .76,
          .02,
          spW + .01,
          .03,
          spD + .01,
          const Color(0xff2c2f33),
          specularOverride: 0.1,
        );
        if (design.waterBottle) {
          // Insulated water bottle standing inside the side bottle pocket
          part(
            rightSign * (w + .03),
            py - spH * 1.05,
            .02,
            spW * .66,
            .34 * spScale,
            spD * .66,
            const Color(0xff64b5f6),
            specularOverride: 0.65,
          );
          part(
            rightSign * (w + .03),
            py - spH * 1.05 - .34 * spScale,
            .02,
            spW * .42,
            .08 * spScale,
            spD * .42,
            const Color(0xff263238),
            specularOverride: 0.35,
          );
        }
      }
    }

    // Left-side pocket / USB port (or swapped to right)
    if (design.leftPocket == 'Túi lưới') {
      final meshColor = Color.lerp(frontPocketColor, Colors.black, 0.25)!;
      final spW = .19 * spScale;
      final spH = .45 * spScale;
      final spD = .24 * spScale;
      final py = sideY(design.leftPocketPos);
      part(
        leftSign * w,
        py,
        .02,
        spW,
        spH,
        spD,
        meshColor,
        specularOverride: 0.05,
      );
      part(
        leftSign * (w + .01),
        py - spH * .76,
        .02,
        spW + .01,
        .03,
        spD + .01,
        const Color(0xff2c2f33),
        specularOverride: 0.1,
      );
    } else if (design.leftPocket == 'Cổng sạc USB') {
      final py = sideY(design.leftPocketPos, fallback: .22);
      part(
        leftSign * (w + .02),
        py,
        .04,
        .08 * spScale,
        .16 * spScale,
        .11 * spScale,
        const Color(0xff23262b),
        specularOverride: 0.3,
      );
      part(
        leftSign * (w + .02 + .07 * spScale),
        py,
        .04,
        .02,
        .08 * spScale,
        .05 * spScale,
        const Color(0xffdce3ea),
        specularOverride: 0.75,
      );
    }

    // Front charm with selectable position
    if (design.charm) {
      final (cx, cy, cz) = switch (design.charmPos) {
        'Phải' => (.57, .44, .60),
        'Đỉnh' => (-.26, -1.12, .22),
        _ => (-.57, .44, .60),
      };
      part(cx, cy, cz, .085, .16, .055, const Color(0xffe6a33a));
    }

    faces.sort((a, b) => a.depth.compareTo(b.depth));
    final paint = Paint()..isAntiAlias = false;
    final shader = image == null
        ? null
        : ui.ImageShader(
            image,
            TileMode.repeated,
            TileMode.repeated,
            Matrix4.identity().storage,
            filterQuality: FilterQuality.medium,
          );
    final surface = Paint()..shader = shader;
    final points = <Offset>[],
        uv = <Offset>[],
        colors = <Color>[],
        indices = <int>[];
    void flush() {
      if (points.isEmpty) return;
      final vertices = ui.Vertices(
        ui.VertexMode.triangles,
        points,
        textureCoordinates: uv,
        colors: colors,
        indices: indices,
      );
      canvas.drawVertices(vertices, BlendMode.modulate, surface);
      vertices.dispose();
      points.clear();
      uv.clear();
      colors.clear();
      indices.clear();
    }

    for (final f in faces) {
      if (f.path != null) {
        flush();
        canvas.drawPath(f.path!, paint..color = f.color);
      } else {
        final k = points.length;
        indices.addAll([k, k + 1, k + 2, k, k + 2, k + 3]);
        points.addAll(f.points!);
        uv.addAll(f.uv!);
        colors.addAll([f.color, f.color, f.color, f.color]);
      }
    }
    flush();
    shader?.dispose();

    // Translucent waterproof rain cover overlay when enabled
    if (design.rainCover) {
      final coverRect = Rect.fromCenter(
        center: const Offset(0, 0.04),
        width: w * 2.18,
        height: 2.55,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(coverRect, const Radius.circular(0.55)),
        Paint()..color = const Color(0x5580b3c9),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(coverRect, const Radius.circular(0.55)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.04
          ..color = const Color(0xaa5a8fa6),
      );
    }

    // Render embroidered monogram text on the front leather patch when facing viewer
    final monogram = design.monogram.trim().toUpperCase();
    if (monogram.isNotEmpty && cs > 0.25) {
      final patchPos = project(.01, -.45, .52);
      final tp = TextPainter(
        text: TextSpan(
          text: monogram,
          style: TextStyle(
            color: monogramColorByName(design.monogramColor).color,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(patchPos.x, patchPos.y);
      canvas.scale(0.011 * cs, 0.011);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    // Render front sticker emblem when facing viewer
    final stickerOpt = stickerByName(design.sticker);
    if (stickerOpt.symbol.isNotEmpty && cs > 0.25) {
      final stickerPos = project(-w * .36, .54, fpFrontZ + .02);
      final tp = TextPainter(
        text: TextSpan(
          text: stickerOpt.symbol,
          style: const TextStyle(
            color: Color(0xffffd54f),
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(stickerPos.x, stickerPos.y);
      canvas.scale(0.012 * cs, 0.012);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(BagPainter old) =>
      tile != old.tile ||
      angle != old.angle ||
      pitch != old.pitch ||
      !design.sameConfig(old.design);
}
