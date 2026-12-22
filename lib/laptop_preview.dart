import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'design.dart';

// LE: metadata length, vertex count, padded JSON ranges, XYZ + normals, triangle indices.
class _Mesh {
  _Mesh(ByteData data) {
    final start = 8 + data.getUint32(0, Endian.little);
    ranges = jsonDecode(
      utf8.decode(Uint8List.sublistView(data, 8, start)),
    ) as Map<String, dynamic>;
    final count = data.getUint32(4, Endian.little);
    vertices = Float32List.sublistView(data, start, start + 24 * count);
    faces = Uint16List.sublistView(data, start + 24 * count);
  }
  late final Map<String, dynamic> ranges;
  late final Float32List vertices;
  late final Uint16List faces;
}

class LaptopPreview extends StatelessWidget {
  const LaptopPreview(
    this.design,
    this.angle, {
    required this.pitch,
    required this.fallback,
    super.key,
  });
  final Design design;
  final Widget fallback;
  final double angle, pitch;
  static final _asset = rootBundle
      .load('assets/models/laptop.mesh')
      .then(_Mesh.new);
  @override
  Widget build(BuildContext context) => FutureBuilder<_Mesh>(
    future: _asset,
    builder: (context, s) {
      if (s.hasError) return fallback;
      if (!s.hasData) return const Center(child: CircularProgressIndicator());
      return CustomPaint(
        size: Size.infinite,
        painter: _LaptopPainter(
          s.data!,
          angle,
          pitch,
          design.copy(),
          design.effectiveScale,
        ),
      );
    },
  );
}

class _LaptopPainter extends CustomPainter {
  _LaptopPainter(this.mesh, this.angle, this.pitch, this.d, this.scale);
  final _Mesh mesh;
  final double angle, pitch, scale;
  final Design d;
  @override
  void paint(Canvas canvas, Size size) {
    final v = mesh.vertices, f = mesh.faces, count = v.length ~/ 6;
    final pos = Float32List(count * 2),
        depth = Float32List(count),
        colors = Int32List(count);
    final c = math.cos(angle),
        s = math.sin(angle),
        ct = math.cos(pitch + .1),
        st = math.sin(pitch + .1);
    final k = math.min(size.width * .78, size.height * .81) * scale;
    canvas.translate(size.width / 2, size.height * .51);
    final body = d.product.colorByName(d.color).color;
    final dark = Color.lerp(body, Colors.black, .35)!;
    final accent = d.accentColor == 'Đồng bộ'
        ? dark
        : accentColorByName(d.accentColor).color;
    final strap = d.strapColor == 'Đồng bộ'
        ? dark
        : strapColorByName(d.strapColor).color;
    final zip = zipperByName(d.zipper).color;
    const trim = Color(0xff212834);
    final gloss = materialByName(d.material).specular;
    final fp = d.frontPocketScale.clamp(.75, 1.25);
    final sp = d.sidePocketScale.clamp(.75, 1.3);
    final active = Uint8List(count);
    final mirror = Uint8List(count);
    void part(
      String name,
      Color tint, {
      bool frontPart = false,
      int side = 0,
      double dx = 0,
      double dz = 0,
      double glossiness = -1,
    }) {
      final range = mesh.ranges[name] as List;
      final first = range[0] as int;
      final end = first + (range[1] as int);
      final spec = glossiness < 0 ? gloss : glossiness;
      final rgb = tint.toARGB32();
      final flip = side != 0 && d.swapSides;
      final slot = side == 1 ? d.pocketPos : d.leftPocketPos;
      final height = switch (slot) {
        'Trên' => .096,
        'Giữa' => -.079,
        _ => -.236,
      };
      for (int i = first; i < end; i++) {
        active[i] = 1;
        final j = i * 6;
        double x = v[j], y = v[j + 1], h = v[j + 2];
        if (frontPart) {
          x *= fp;
          h = (h + .197) * fp - .197;
        }
        if (side != 0) {
          x = side * .3 + (x - side * .3) * sp;
          y = (y + .125) * sp - .125;
          h = (h + .236) * sp + height;
          if (flip) {
            x = -x;
            mirror[i] = 1;
          }
        }
        if (name.startsWith('Strap')) {
          final center = name == 'Strap_R' ? 0.197 : -.197;
          final weight = ((y - .055) / .1).clamp(0, 1);
          x += (x - center) * (d.strapWidthScale - 1) * weight;
        }

        if ((name == 'Charm' || name == 'Loop') && d.charmPos == 'Đỉnh') {
          y += .082;
        }
        x += dx;
        h += dz;
        if (name == 'Rain') {
          x *= (d.pocket == 'Không gắn' && d.leftPocket == 'Không gắn')
              ? .84
              : 1 + .24 * (sp - 1);
        }
        final z = -s * x - c * y;
        pos[i * 2] = k * (c * x - s * y);
        pos[i * 2 + 1] = k * (st * z - ct * h);
        depth[i] = ct * z + st * h;
        final normalX = flip ? -v[j + 3] : v[j + 3];
        final nx = c * normalX - s * v[j + 4], nz = -s * normalX - c * v[j + 4];
        final ny = ct * v[j + 5] - st * nz, facing = ct * nz + st * v[j + 5];
        final light =
            .48 + .67 * math.max(0.0, -.48 * nx + .64 * ny + .6 * facing);
        final shine =
            6 +
            (18 + spec * 95) *
                math.pow(
                  math.max(0.0, -.27 * nx + .36 * ny + .89 * facing),
                  9 + spec * 16,
                );
        int channel(int shift) =>
            (((rgb >> shift) & 255) * light + shine).round().clamp(0, 255);
        colors[i] =
            (name == 'Rain' ? 0x98000000 : 0xff000000) |
            (channel(16) << 16) |
            (channel(8) << 8) |
            channel(0);
      }
    }

    part('Body', body);
    part('TopPull', zip, glossiness: .7);
    for (final name in ['Handle', 'Strap_L', 'Strap_R']) {
      part(name, strap);
    }
    part('Front', accent, frontPart: true);
    part('Label', const Color(0xffd2b994));
    if (d.zipperLayout != 'Dọc nhanh') {
      part('ZipH', zip, frontPart: true, glossiness: .7);
      part('PullH', zip, frontPart: true, glossiness: .7);
    }
    if (['Hai tầng', 'Đa ngăn'].contains(d.zipperLayout)) {
      part('ZipTop', zip, glossiness: .7);
    }
    if (['Dọc nhanh', 'Đa ngăn'].contains(d.zipperLayout)) {
      part('ZipV', zip, frontPart: true, glossiness: .7);
    }
    if (d.reflective) {
      part('Reflect', const Color(0xffedf2f7), frontPart: true, glossiness: 1);
    }
    if (d.pocket != 'Không gắn') {
      part('PocketR', accent, side: 1);
      if (d.pocket == 'Túi khóa kéo') {
        part('ZipR', zip, side: 1, glossiness: .7);
      } else {
        part('RimR', trim, side: 1);
        if (d.waterBottle) {
          part('Bottle', const Color(0xff64b5f6), side: 1);
          part('Cap', trim, side: 1);
        }
      }
    }
    if (d.leftPocket == 'Túi lưới') {
      part('PocketL', accent, side: -1);
      part('RimL', trim, side: -1);
      for (int j = 0; j < 6; j++) {
        part('Weave$j', const Color(0xff8492a0), side: -1);
      }
    } else if (d.leftPocket == 'Cổng sạc USB') {
      part('USB', trim, side: -1);
      part('Port', const Color(0xffc6cccf), side: -1);
      part('PortIn', Colors.black, side: -1);
    }
    if (d.chestStrap) {
      part('Chest', trim);
      part('Buckle', zip);
    }
    if (d.backZip) {
      part('RearZip', zip);
      part('RearPull', zip);
    }
    if (d.charm) {
      final top = d.charmPos == 'Đỉnh';
      final dx = top ? 0.16 : .19 + (d.charmPos == 'Phải' ? 0.19 : -.19) * fp;
      final dz = top ? 0.397 : .121 * (fp - 1);
      part('Charm', const Color(0xfff5a736), dx: dx, dz: dz);
      part('Loop', zip, dx: dx, dz: dz);
    }
    if (d.rainCover) {
      part('Rain', const Color(0xff5991b1), glossiness: .55);
    }
    final order = <int>[];
    final distances = Float32List(f.length ~/ 3);
    for (int j = 0; j < f.length; j += 3) {
      if (active[f[j]] == 0) {
        continue;
      }
      final a = f[j] * 2, b = f[j + 1] * 2, d = f[j + 2] * 2;
      if ((mirror[f[j]] == 1 ? -1 : 1) *
              ((pos[b] - pos[a]) * (pos[d + 1] - pos[a + 1]) -
                  (pos[b + 1] - pos[a + 1]) * (pos[d] - pos[a])) >=
          0) {
        continue;
      }
      distances[j ~/ 3] = depth[f[j]] + depth[f[j + 1]] + depth[f[j + 2]];
      order.add(j ~/ 3);
    }
    order.sort((a, b) => distances[a].compareTo(distances[b]));
    final indices = Uint16List(order.length * 3);
    for (int i = 0; i < order.length; i++) {
      indices.setRange(i * 3, i * 3 + 3, f, order[i] * 3);
    }
    final geometry = ui.Vertices.raw(
      ui.VertexMode.triangles,
      pos,
      colors: colors,
      indices: indices,
    );
    canvas.drawVertices(geometry, BlendMode.dst, Paint()..color = Colors.white);
    geometry.dispose();
    if (c > .22 && !d.rainCover) {
      void mark(
        String text,
        double x,
        double y,
        double h,
        double width,
        double height,
        Color color,
      ) {
        if (text.isEmpty) return;
        final tp = TextPainter(
          text: TextSpan(
            text: text,
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final ratio = k * math.min(width / tp.width, height / tp.height);
        canvas.save();
        canvas.translate(
          k * (c * x - s * y),
          k * (st * (-s * x - c * y) - ct * h),
        );
        canvas.transform(
          Float64List.fromList([
            c,
            -s * st,
            0,
            0,
            0,
            ct,
            0,
            0,
            0,
            0,
            1,
            0,
            0,
            0,
            0,
            1,
          ]),
        );
        canvas.scale(ratio);
        tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
        canvas.restore();
        tp.dispose();
      }

      mark(
        d.monogram.trim().toUpperCase(),
        0,
        -.304,
        .181,
        .17,
        .054,
        monogramColorByName(d.monogramColor).color,
      );
      mark(
        stickerByName(d.sticker).symbol,
        -.086 * fp,
        -.35,
        -.197,
        .105 * fp,
        .11 * fp,
        const Color(0xffffd54f),
      );
    }
  }

  @override
  bool shouldRepaint(_LaptopPainter old) =>
      old.angle != angle ||
      old.pitch != pitch ||
      !d.sameConfig(old.d) ||
      old.scale != scale;
}
