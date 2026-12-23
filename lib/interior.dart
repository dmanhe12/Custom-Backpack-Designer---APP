import 'package:material_ui/material_ui.dart';

import 'design.dart';

class BagInterior extends StatelessWidget {
  const BagInterior(this.design, {super.key});
  final Design design;
  @override
  Widget build(BuildContext context) {
    final shell = design.product.colorByName(design.color).color;
    final cloth = defaultColors
        .firstWhere(
          (e) => e.name == design.lining,
          orElse: () => defaultColors.first,
        )
        .color;
    return Semantics(
      label: 'Bên trong · ${design.interiorSummary}',
      child: CustomPaint(
        painter: _Lining(
          shell,
          cloth,
          design.sleeve,
          design.innerZip,
          design.mini,
        ),
        child: const Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: EdgeInsets.only(bottom: 4),
            child: Text('Minh họa bên trong', style: TextStyle(fontSize: 11)),
          ),
        ),
      ),
    );
  }
}

class _Lining extends CustomPainter {
  _Lining(this.shell, this.cloth, this.sleeve, this.zip, this.mini);
  final Color shell, cloth;
  final bool sleeve, zip, mini;
  @override
  void paint(Canvas canvas, Size size) {
    if (size.height <= 24) return;
    final h = size.height - 24;
    final w = mini ? 192.0 : 174.0;
    final scale = (h / 232).clamp(0.0, size.width / (w + 20));
    canvas.translate(size.width / 2, 6);
    canvas.scale(scale);
    Color shade(double a) =>
        Color.lerp(cloth, a < 0 ? Colors.black : Colors.white, a.abs())!;
    void panel(
      double width,
      double top,
      double bottom,
      double radius,
      Color a,
      Color b,
    ) {
      final rect = Rect.fromLTRB(-width / 2, top, width / 2, bottom);
      final shape = RRect.fromRectAndRadius(rect, Radius.circular(radius));
      canvas.drawShadow(Path()..addRRect(shape), Colors.black54, 4, false);
      canvas.drawRRect(
        shape,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [a, b],
          ).createShader(rect),
      );
      canvas.drawRRect(
        shape,
        Paint()
          ..color = Colors.black26
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }

    void seam(double width, double top, double bottom, double radius) {
      final path = Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(-width / 2, top, width / 2, bottom),
            Radius.circular(radius),
          ),
        );
      final paint = Paint()
        ..color = Colors.white54
        ..strokeWidth = .85
        ..style = PaintingStyle.stroke;
      for (final metric in path.computeMetrics()) {
        for (double offset = 0; offset < metric.length; offset += 4.5) {
          canvas.drawPath(metric.extractPath(offset, offset + 2.4), paint);
        }
      }
    }

    panel(54, 1, 48, 13, shell, Colors.black);
    panel(40, 7, 42, 8, shade(.2), cloth);
    panel(
      w,
      14,
      228,
      mini ? 53 : 30,
      shell,
      Color.lerp(shell, Colors.black, .4)!,
    );
    panel(w - 15, 22, 219, mini ? 47 : 25, shade(-.45), shade(.16));
    panel(w - 34, 36, 203, 22, cloth, shade(-.27));
    seam(w - 8, 18, 222, mini ? 50 : 27);
    seam(w - 42, 40, 199, 19);
    // Shading along the lining shows the depth of the open compartment.
    final inner = Rect.fromLTRB(-w / 2 + 17, 36, w / 2 - 17, 203);
    canvas.drawRRect(
      RRect.fromRectAndRadius(inner, const Radius.circular(22)),
      Paint()
        ..shader = const RadialGradient(
          radius: .76,
          colors: [Colors.transparent, Colors.black26, Colors.black45],
          stops: [.38, .76, 1],
        ).createShader(inner),
    );
    panel(48, 48, 61, 2, shade(.65), shade(.4));
    final tag = TextPainter(
      text: const TextSpan(
        text: 'PackCraft',
        style: TextStyle(
          fontSize: 7,
          fontWeight: FontWeight.w800,
          color: Colors.black87,
          letterSpacing: .4,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tag.paint(canvas, Offset(-tag.width / 2, 54.5 - tag.height / 2));
    tag.dispose();
    if (sleeve) {
      panel(w - 38, 82, 198, 8, shade(.26), shade(-.1));
      seam(w - 46, 86, 194, 5);
      panel(w - 38, 81, 89, 4, shell, shell);
      panel(23, 63, 109, 5, shell, Color.lerp(shell, Colors.black, .3)!);
    }
    if (zip) {
      panel(w - 52, 127, 189, 9, shade(.16), cloth);
      seam(w - 59, 130, 185, 7);
      panel(w - 65, 136, 141, 2, Colors.black87, Colors.black54);
      for (double x = -48; x <= 48; x += 3) {
        canvas.drawLine(
          Offset(x, 137),
          Offset(x, 140),
          Paint()..color = Colors.white60,
        );
      }
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(35, 137, 6, 16),
          const Radius.circular(2),
        ),
        Paint()..color = const Color(0xffd1d5da),
      );
    }
    panel(w - 8, 194, 228, 16, shell, Color.lerp(shell, Colors.black, .28)!);
    seam(w - 16, 198, 224, 13);
  }

  @override
  bool shouldRepaint(_Lining old) =>
      shell != old.shell ||
      cloth != old.cloth ||
      sleeve != old.sleeve ||
      zip != old.zip ||
      mini != old.mini;
}
