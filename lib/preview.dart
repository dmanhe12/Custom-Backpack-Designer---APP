import 'panel_images.dart';
import 'charm_mesh.dart';
import 'rolltop_zip.dart';

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'canvas_weave.dart';
import 'design.dart';
import 'laptop_preview.dart';

export 'canvas_weave.dart' show bagTexture;

class BagPreview extends StatelessWidget {
  const BagPreview(this.design, this.angle, {this.pitch = 0, super.key});
  final Design design;
  final double angle;
  final double pitch;
  @override
  Widget build(BuildContext context) {
    final fallback = FutureBuilder<PanelImages>(
      future: panelImages(design.material, design.sticker, design.pattern),
      builder: (_, snapshot) => CustomPaint(
        painter: BagPainter(
          design.copy(),
          angle,
          pitch: pitch,
          tile: snapshot.data?.$1,
          decal: snapshot.data?.$2,
        ),
        size: Size.infinite,
      ),
    );
    final school = design.schoolAsset;
    if (school != null) {
      final photo = Image.asset(
        'assets/laptop/$school.png',
        fit: BoxFit.contain,
        color: design.pattern == null
            ? design.product.colorByName(design.color).color
            : Colors.white,
        colorBlendMode: BlendMode.modulate,
        semanticLabel: design.product.name,
      );
      if (!design.customFabric) return photo;
      return FutureBuilder<ui.Image?>(
        future: bagTexture(design.material, design.pattern),
        builder: (_, snapshot) => !snapshot.hasData
            ? photo
            : ShaderMask(
                blendMode: BlendMode.modulate,
                shaderCallback: (bounds) => ui.ImageShader(
                  snapshot.data!,
                  TileMode.mirror,
                  TileMode.mirror,
                  Matrix4.diagonal3Values(
                    bounds.shortestSide / 800,
                    bounds.shortestSide / 800,
                    1,
                  ).storage,
                  filterQuality: FilterQuality.medium,
                ),
                child: photo,
              ),
      );
    }
    return design.usesMesh
        ? LaptopPreview(design, angle, pitch: pitch, fallback: fallback)
        : fallback;
  }
}

// Rounded 3D surfaces with depth sorting, 2-axis orbit, material sheen, and directional light.
class BagPainter extends CustomPainter {
  BagPainter(this.design, this.angle, {this.pitch = 0, this.tile, this.decal});
  final ui.Image? tile, decal;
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

    final custom = design.customFabric && tile != null;
    final printed = custom && design.pattern != null;
    final body = printed
        ? Colors.white
        : design.product.colorByName(design.color).color;
    final dark = Color.lerp(body, Colors.black, printed ? .07 : .35)!;
    final woven = design.material == 'Canvas' && !printed;
    final textured = woven || tile != null;
    final density =
        (tile?.width ?? 0) / (design.material == 'Da PU' ? .98 : .32);
    final faces = <({double depth, int start})>[];
    final positions = <double>[];
    final texels = <double>[];
    final colors = <int>[];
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
      bool cloth = false,
      bool canvasOnly = false,
      double power = .55,
      double? specularOverride,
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
          final point = project(px, py, pz);
          return (x: point.x, y: point.y, z: point.z, px: px, py: py, pz: pz);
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

      final coated = !custom && !woven && tile != null && cloth && !canvasOnly;
      final along = coated
          ? distances(33, (j) {
              final t = 2 * math.pi * j / 32;
              return Offset(w * signed(math.cos(t)), d * signed(math.sin(t)));
            })
          : null;
      final down = coated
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
          faces.add((depth: (a.z + b.z + c.z + e.z) / 4, start: colors.length));
          // Project in object space so the weave rotates with each panel.
          final localZ = (nz * ct + ny * st);
          final ax = (cs * nx - sn * localZ).abs();
          final ay = (ct * ny - st * nz).abs();
          final az = (sn * nx + cs * localZ).abs();
          for (final point in [a, b, c, e]) {
            positions
              ..add(point.x)
              ..add(point.y);
            colors.add(tint.toARGB32());
            if (!textured) continue;
            if (custom &&
                cloth &&
                (!printed || color == body || color == dark)) {
              final u = ax > ay && ax > az ? point.pz : point.px;
              final v = ay > ax && ay > az ? point.pz : point.py;
              texels
                ..add(256 + u * 310)
                ..add(256 + v * 310);
              continue;
            }
            if (!woven && along != null && down != null) {
              final corner = (colors.length - 1) % 4;
              texels
                ..add(along[corner >= 2 ? j + 1 : j])
                ..add(down[corner == 1 || corner == 2 ? i + 1 : i]);
              continue;
            }
            if (!cloth || !woven) {
              texels
                ..add(5.5)
                ..add(5.5);
              continue;
            }
            final u = ax > ay && ax > az ? point.pz : point.px;
            final v = ay > ax && ay > az ? point.pz : -point.py;
            texels
              ..add((u * .96 + v * .28) * 650)
              ..add((v * .96 - u * .28) * 650);
          }
        }
      }
    }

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
    final spScale = design.rightScale.clamp(0.75, 1.30);
    Color sideColor(String? name) => name == null
        ? frontPocketColor
        : name == 'Đồng bộ'
        ? Color.lerp(body, Colors.black, .35)!
        : accentColorByName(name).color;

    final stScale = design.strapWidthScale.clamp(0.75, 1.30);

    // Shoulder straps & top handle
    for (final side in [-1, 1]) {
      part(
        side * .4,
        .04,
        -.53,
        .13 * stScale,
        1.02,
        .14,
        strapColor,
        cloth: true,
        canvasOnly: true,
      );
      part(
        side * .19,
        -1.23,
        0,
        .065 * stScale,
        .17,
        .07,
        strapColor,
        cloth: true,
        canvasOnly: true,
      );
    }
    part(
      0,
      -1.38,
      0,
      .23,
      .065 * stScale,
      .07,
      strapColor,
      canvasOnly: true,
      cloth: true,
    );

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
    part(0, 0, 0, w, 1.23, .48, body, cloth: true, power: roundness);

    // Top main compartment zipper
    part(0, -1.04, .18, w * .68, .022, .022, zipColor, specularOverride: 0.55);

    // Front pocket & configurable zipper positions
    final fpW = w * .72 * fpScale;
    final fpH = .44 * fpScale;
    final fpD = .18 * fpScale;
    final fpFrontZ = .42 + fpD;
    final centerY = .49 - design.frontShift * .09;
    part(0, centerY, .42, fpW, fpH, fpD, frontPocketColor, cloth: true);
    final layout = design.zipperLayout;
    // A triangle uses a duplicated last corner in the quad painter.
    void zipper(
      double x,
      double y,
      double z,
      double length, {
      bool vertical = false,
    }) {
      final pts = List.generate(zipPoints.length ~/ 3, (i) {
        final u = zipPoints[i * 3] * length, v = zipPoints[i * 3 + 1] * length;
        return project(
          x + (vertical ? -v : u),
          y - (vertical ? u : v),
          z + zipPoints[i * 3 + 2] * length,
        );
      });
      for (int i = 0; i < zipIndices.length; i += 3) {
        final a = pts[zipIndices[i]],
            b = pts[zipIndices[i + 1]],
            c = pts[zipIndices[i + 2]];
        faces.add((depth: (a.z + b.z + c.z) / 3, start: colors.length));
        for (final point in [a, b, c, c]) {
          positions
            ..add(point.x)
            ..add(point.y);
          colors.add(zipColor.toARGB32());
          if (textured) {
            texels
              ..add(5.5)
              ..add(5.5);
          }
        }
      }
    }

    if (layout != 'Dọc nhanh') {
      zipper(0, centerY - fpH * .41, fpFrontZ, fpW * 1.6);
    }
    if (layout == 'Hai tầng' || layout == 'Đa ngăn') {
      zipper(0, centerY + fpH * .12, fpFrontZ, fpW * 1.38);
    }
    if (layout == 'Dọc nhanh' || layout == 'Đa ngăn') {
      zipper(fpW * .54, centerY, fpFrontZ, fpH * 1.26, vertical: true);
    }
    // Front reflective strip
    if (design.reflective) {
      part(
        0,
        centerY + fpH * .52,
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
      part(0, -.44, .47, w * .98, .57, .10, body, cloth: true, power: .34);
      for (final x in [-.52, .52]) {
        part(
          x,
          -.03,
          .57,
          .06,
          .32,
          .04,
          webbing,
          canvasOnly: true,
          cloth: true,
        );
      }
    } else if (design.model == 'Rolltop') {
      part(0, -1.08, 0, 1, .22, .54, frontPocketColor, cloth: true);
      part(
        0,
        -.73,
        .47,
        .075,
        .42,
        .05,
        webbing,
        canvasOnly: true,
        cloth: true,
      );
    } else if (design.model == 'Trail') {
      for (final y in [-.48, .38]) {
        part(
          0,
          y,
          .12,
          w * 1.03,
          .064,
          .48,
          webbing,
          canvasOnly: true,
          cloth: true,
          power: .45,
        );
      }
    } else if (design.model == 'Mini') {
      part(0, .3, .53, .58, .24, .12, frontPocketColor, cloth: true);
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
        sideColor(design.rightTint),
        canvasOnly: !isZip,
        cloth: true,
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
      final meshColor = Color.lerp(
        sideColor(design.leftTint),
        Colors.black,
        0.25,
      )!;
      final spW = .19 * design.leftScale;
      final spH = .45 * design.leftScale;
      final spD = .24 * design.leftScale;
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
        .08 * design.leftScale,
        .16 * design.leftScale,
        .11 * design.leftScale,
        design.leftTint == null
            ? const Color(0xff23262b)
            : sideColor(design.leftTint),
        specularOverride: 0.3,
      );
      part(
        leftSign * (w + .02 + .07 * design.leftScale),
        py,
        .04,
        .02,
        .08 * design.leftScale,
        .05 * design.leftScale,
        const Color(0xffdce3ea),
        specularOverride: 0.75,
      );
    }

    final charm = design.charm ? CharmMesh(design.charmId) : null;
    final offset = colors.length;
    if (charm != null) {
      final top = design.charmPos == 'Đỉnh';
      final x = top ? 0.0 : (design.charmPos == 'Phải' ? 1 : -1) * fpW * .74;
      final y = top ? -.94 : centerY - fpH * .41;
      final z = top ? .58 : fpFrontZ + .112;
      final p = charm.points;
      final depths = Float32List(charm.colors.length);
      for (int i = 0; i < depths.length; i++) {
        final a = project(
          x + p[3 * i] * .62,
          y - p[3 * i + 1] * .62,
          z + p[3 * i + 2] * .62,
        );
        positions
          ..add(a.x)
          ..add(a.y);
        depths[i] = a.z;
        colors.add(charm.colors[i]);
        if (textured) {
          texels
            ..add(5.5)
            ..add(5.5);
        }
      }
      final idx = charm.indices;
      for (int i = 0; i < idx.length; i += 3) {
        faces.add((
          start: -1 - i,
          depth: (depths[idx[i]] + depths[idx[i + 1]] + depths[idx[i + 2]]) / 3,
        ));
      }
    }
    faces.sort((a, b) => a.depth.compareTo(b.depth));
    // Keep the original depth order for both fabric and hardware.
    final indices = Uint16List(faces.length * 6);
    var cursor = 0;
    for (final face in faces) {
      if (face.start < 0) {
        for (int k = 0; k < 3; k++) {
          indices[cursor++] = offset + charm!.indices[-1 - face.start + k];
        }
        continue;
      }
      for (final corner in const [0, 1, 2, 0, 2, 3]) {
        indices[cursor++] = face.start + corner;
      }
    }
    final geometry = ui.Vertices.raw(
      ui.VertexMode.triangles,
      Float32List.fromList(positions),
      colors: Int32List.fromList(colors),
      textureCoordinates: textured ? Float32List.fromList(texels) : null,
      indices: Uint16List.sublistView(indices, 0, cursor),
    );
    final paint = Paint()..color = Colors.white;
    if (textured) {
      paint.shader = woven
          ? canvasWeave(scale * 3)
          : finishShader(tile!, mirrored: custom);
    }
    canvas.drawVertices(
      geometry,
      textured ? BlendMode.modulate : BlendMode.dst,
      paint,
    );
    geometry.dispose();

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

    if (decal != null && cs > .25) {
      final center = project(-w * .31, centerY + .06, fpFrontZ + .02);
      canvas.save();
      canvas.translate(center.x, center.y);
      canvas.skew(0, -sn * st / cs);
      canvas.scale(cs, ct);
      drawDecal(canvas, decal!, .35 * fpScale);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(BagPainter old) =>
      decal != old.decal ||
      tile != old.tile ||
      angle != old.angle ||
      pitch != old.pitch ||
      !design.sameConfig(old.design);
}
