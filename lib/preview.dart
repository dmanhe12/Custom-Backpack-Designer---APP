import 'package:material_ui/material_ui.dart';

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
    return LaptopPreview(
      design,
      angle,
      pitch: pitch,
      fallback: const Icon(Icons.broken_image_outlined),
    );
  }
}
