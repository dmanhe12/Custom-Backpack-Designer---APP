import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'design.dart';

class BagPreview extends StatelessWidget {
  const BagPreview(this.design, this.angle, {super.key});
  final Design design;
  final double angle;
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: BagPainter(design.copy(), angle),
    size: Size.infinite,
  );
}

// Rounded 3D surfaces with depth sorting and directional light.
class BagPainter extends CustomPainter {
  BagPainter(this.design, this.angle);
  final Design design;
  final double angle;
  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.height / 3.7, size.width / 3.2);
    canvas.translate(size.width / 2, size.height * .52);
    canvas.scale(scale);
    canvas.drawOval(
      const Rect.fromLTWH(-1.08, 1.31, 2.16, .17),
      Paint()..color = const Color(0x210c2920),
    );
    final faces = <({double depth, Path path, Color color})>[];
    final cs = math.cos(angle), sn = math.sin(angle);
    void part(
      double x,
      double y,
      double z,
      double w,
      double h,
      double d,
      Color color, {
      double power = .55,
    }) {
      double signed(double a) => a.sign * math.pow(a.abs(), power).toDouble();
      final rows = List.generate(15, (i) {
        final lat = math.pi * (i / 14 - .5);
        return List.generate(33, (j) {
          final lon = 2 * math.pi * j / 32;
          final px = x + w * signed(math.cos(lat)) * signed(math.cos(lon));
          final py = y + h * signed(math.sin(lat));
          final pz = z + d * signed(math.cos(lat)) * signed(math.sin(lon));
          final rx = cs * px + sn * pz, rz = cs * pz - sn * px;
          return (x: rx, y: py * .98 + rz * .2, z: rz * .98 - py * .2);
        });
      });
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
          final tint = Color.lerp(
            Color.lerp(Colors.black, color, .65),
            color,
            light,
          )!;
          faces.add((
            depth: (a.z + b.z + c.z + e.z) / 4,
            path: Path()
              ..moveTo(a.x, a.y)
              ..lineTo(b.x, b.y)
              ..lineTo(c.x, c.y)
              ..lineTo(e.x, e.y)
              ..close(),
            color: tint,
          ));
        }
      }
    }

    final body = colors[design.color]!,
        dark = Color.lerp(body, Colors.black, .35)!;
    final w = design.laptop ? 0.85 : .91;
    for (final side in [-1, 1]) {
      part(side * .4, .04, -.53, .13, 1.02, .14, dark);
      part(side * .19, -1.23, 0, .065, .17, .07, dark);
    }
    part(0, -1.38, 0, .23, .065, .07, dark);
    part(0, 0, 0, w, 1.23, .48, body, power: design.laptop ? 0.40 : .72);
    part(0, .49, .42, w * .72, .44, .18, dark);
    part(0, .31, .59, w * .58, .023, .018, const Color(0xffc6b998));
    part(.01, -.45, .48, .21, .09, .035, const Color(0xffd2b994));
    if (design.pocket != 'Không gắn') {
      part(
        w,
        .51,
        .02,
        .21,
        .48,
        design.pocket == 'Túi khóa kéo' ? 0.34 : .23,
        dark,
      );
    }
    if (design.charm) {
      part(-.57, .44, .6, .085, .16, .055, const Color(0xffe6a33a));
    }
    faces.sort((a, b) => a.depth.compareTo(b.depth));
    final paint = Paint()..isAntiAlias = false;
    for (final f in faces) {
      canvas.drawPath(f.path, paint..color = f.color);
    }
  }

  @override
  bool shouldRepaint(BagPainter old) => true;
}
