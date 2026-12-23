import 'panel_images.dart';
import 'charm_mesh.dart';
import 'rolltop_zip.dart';

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'canvas_weave.dart';
import 'design.dart';

// LE: metadata length, vertex count, padded JSON ranges, XYZ + normals, triangle indices.
class _Mesh {
  _Mesh(ByteData data, ByteData pouch) {
    final start = 8 + data.getUint32(0, Endian.little);
    ranges = jsonDecode(
      utf8.decode(Uint8List.sublistView(data, 8, start)),
    ) as Map<String, dynamic>;
    final count = data.getUint32(4, Endian.little);
    vertices = Float32List.sublistView(data, start, start + 24 * count);
    faces = Uint16List.sublistView(data, start + 24 * count);
    final sport = ranges.containsKey('Front_Pocket');
    final verts = vertices.toList(), indices = faces.toList();
    // Anchor the paired cases to the front surface of this particular shell.
    double surface(double center) {
      var depth = 0.0;
      for (final part in ['Body', 'Front', 'Front_Pocket']) {
        final range = ranges[part] as List?;
        if (range == null) continue;
        for (int i = range[0]; i < range[0] + range[1]; i++) {
          if (vertices[i * 6].abs() < .18 &&
              (vertices[i * 6 + 2] - center).abs() < .105) {
            depth = math.max(depth, -vertices[i * 6 + 1]);
          }
        }
      }
      return depth + .026;
    }

    upperDepth = surface(.115);
    lowerDepth = surface(-.215);
    final n = pouch.getUint32(0, Endian.little);
    final points = Float32List.sublistView(pouch, 4, 4 + 24 * n);
    final triangles = Uint16List.sublistView(pouch, 4 + 24 * n);
    for (final side in [-1, 1]) {
      final first = verts.length ~/ 6;
      ranges[side < 0 ? 'CaseL' : 'CaseR'] = [first, n];
      for (int j = 0; j < points.length; j += 6) {
        verts.addAll([
          side * (.105 - points[j] * .133),
          points[j + 1] * .10,
          points[j + 2] * .136,
          -side * points[j + 3],
          points[j + 4],
          points[j + 5],
        ]);
      }
      for (int j = 0; j < triangles.length; j += 3) {
        indices.addAll([
          first + triangles[j],
          first + triangles[j + (side < 0 ? 1 : 2)],
          first + triangles[j + (side < 0 ? 2 : 1)],
        ]);
      }
    }
    // Collect front-surface triangles so every zipper conforms tightly to the
    // exact curved shell/pocket of this model instead of floating in mid-air.
    final surfaceTris = <int>[];
    final surfaceRanges = <List<int>>[];
    for (final name in ['Front_Pocket', 'Front', 'Body']) {
      final r = ranges[name] as List?;
      if (r != null) {
        surfaceRanges.add([r[0] as int, (r[0] as int) + (r[1] as int)]);
      }
    }
    bool inSurface(int idx) {
      for (final r in surfaceRanges) {
        if (idx >= r[0] && idx < r[1]) return true;
      }
      return false;
    }

    for (int t = 0; t < faces.length; t += 3) {
      final a = faces[t], b = faces[t + 1], c = faces[t + 2];
      if (inSurface(a) && inSurface(b) && inSurface(c)) {
        surfaceTris.add(t);
      }
    }

    double frontDepthAt(double px, double pz) {
      var best = -1e9;
      for (final t in surfaceTris) {
        final i0 = faces[t] * 6, i1 = faces[t + 1] * 6, i2 = faces[t + 2] * 6;
        final x0 = vertices[i0], z0 = vertices[i0 + 2];
        final x1 = vertices[i1], z1 = vertices[i1 + 2];
        final x2 = vertices[i2], z2 = vertices[i2 + 2];
        if (px < math.min(x0, math.min(x1, x2)) - 1e-4 ||
            px > math.max(x0, math.max(x1, x2)) + 1e-4 ||
            pz < math.min(z0, math.min(z1, z2)) - 1e-4 ||
            pz > math.max(z0, math.max(z1, z2)) + 1e-4) {
          continue;
        }
        final det = (z1 - z2) * (x0 - x2) + (x2 - x1) * (z0 - z2);
        if (det.abs() < 1e-9) continue;
        final w0 = ((z1 - z2) * (px - x2) + (x2 - x1) * (pz - z2)) / det;
        final w1 = ((z2 - z0) * (px - x2) + (x0 - x2) * (pz - z2)) / det;
        final w2 = 1.0 - w0 - w1;
        if (w0 >= -1e-3 && w1 >= -1e-3 && w2 >= -1e-3) {
          final y =
              w0 * vertices[i0 + 1] +
              w1 * vertices[i1 + 1] +
              w2 * vertices[i2 + 1];
          if (-y > best) best = -y;
        }
      }
      if (best > -1e8) return best;
      var nearestDist = 1e9;
      var fallback = 0.25;
      for (final r in surfaceRanges) {
        for (int i = r[0]; i < r[1]; i++) {
          final dx = vertices[i * 6] - px;
          final dz = vertices[i * 6 + 2] - pz;
          final dist = dx * dx + dz * dz;
          if (dist < nearestDist) {
            nearestDist = dist;
            fallback = -vertices[i * 6 + 1];
          }
        }
      }
      return fallback;
    }

    final fpRange =
        (ranges['Front_Pocket'] ?? ranges['Front'] ?? ranges['Body']) as List;
    var fpMinX = 1e9, fpMaxX = -1e9, fpMinZ = 1e9, fpMaxZ = -1e9;
    for (
      int i = fpRange[0] as int;
      i < (fpRange[0] as int) + (fpRange[1] as int);
      i++
    ) {
      final vx = vertices[i * 6], vz = vertices[i * 6 + 2];
      if (vx < fpMinX) fpMinX = vx;
      if (vx > fpMaxX) fpMaxX = vx;
      if (vz < fpMinZ) fpMinZ = vz;
      if (vz > fpMaxZ) fpMaxZ = vz;
    }
    final fpCx = (fpMinX + fpMaxX) / 2;
    final fpCz = (fpMinZ + fpMaxZ) / 2;
    final fpW = fpMaxX - fpMinX;
    final fpH = fpMaxZ - fpMinZ;

    void zipper(
      String id,
      double x,
      double h,
      double length, {
      bool vertical = false,
    }) {
      final first = verts.length ~/ 6;
      ranges[id] = [first, zipPoints.length ~/ 3];
      for (int i = 0; i < zipPoints.length; i += 3) {
        final u = zipPoints[i] * length, v = zipPoints[i + 1] * length;
        final px = x + (vertical ? -v : u);
        final pz = h + (vertical ? u : v);
        final trackX = vertical ? x : px;
        final trackZ = vertical ? pz : h;
        final depth = math.max(
          frontDepthAt(trackX, trackZ),
          frontDepthAt(px, pz),
        );
        verts.addAll([
          px,
          -depth - zipPoints[i + 2] * length,
          pz,
          0,
          -1,
          0,
        ]);
      }
      indices.addAll(zipIndices.map((i) => first + i));
    }

    if (sport) {
      zipper('BasicRoll', fpCx, fpMaxZ - math.min(fpH * .20, .08), fpW * .72);
      zipper('ExtraRoll', fpCx, fpMinZ + fpH * .44, fpW * .70);
      zipper(
        'VerticalRoll',
        fpMaxX - fpW * .24,
        fpCz,
        math.min(fpH * .65, .22),
        vertical: true,
      );
    } else {
      zipper('BasicRoll', fpCx, fpMaxZ - fpH * .19, fpW * .80);
      zipper('ExtraRoll', fpCx, fpMaxZ + .058, fpW * .80);
      zipper(
        'VerticalRoll',
        fpMaxX - fpW * .20,
        fpCz,
        math.min(fpH * .60, .25),
        vertical: true,
      );
    }
    for (int id = 0; id < charmNames.length; id++) {
      final charm = CharmMesh(id);
      final first = verts.length ~/ 6;
      ranges['Pendant$id'] = [first, charm.colors.length];
      for (int i = 0; i < charm.points.length; i += 3) {
        final p = charm.points, n = charm.normal;
        verts.addAll([
          p[i] * .218,
          -p[i + 2] * .218,
          p[i + 1] * .218,
          n[i],
          -n[i + 2],
          n[i + 1],
        ]);
      }
      indices.addAll(charm.indices.map((i) => first + i));
    }
    assert(verts.length ~/ 6 < 65536);
    vertices = Float32List.fromList(verts);
    faces = Uint16List.fromList(indices);
  }
  late final double upperDepth, lowerDepth;
  late final Map<String, dynamic> ranges;
  late Float32List vertices;
  late Uint16List faces;

  static const fabricParts = {
    'CaseL',
    'CaseR',
    'Body',
    'Bottom',
    'BackPanel',
    'Front_Pocket',
    'Bottle_Pocket',
    'Pouch_Sleeve',
    'Front',
    'PocketR',
    'PocketL',
    'Strap_L',
    'Strap_R',
    'Handle',
    'Closure',
    'Strap_Left',
    'Strap_Right',
  };

  // UVs stay in model space when the camera or a pocket moves. Non-fabric
  // vertices sample the white thread highlight, preserving their original tint.
  late final Float32List weaveUV = _weaveCoordinates();

  final _finishUV = <String, Float32List>{};
  Float32List finishUV(Design d) {
    if (d.customFabric) {
      final accent = d.pattern == null || d.accentColor == 'Đồng bộ';
      final straps = d.pattern == null || d.strapColor == 'Đồng bộ';
      return _finishUV.putIfAbsent(
        'print-$accent-$straps',
        () => _weaveCoordinates(
          parts: {
            'Body',
            'Bottom',
            'BackPanel',
            if (accent) ...[
              'CaseL',
              'CaseR',
              'Front',
              'Front_Pocket',
              'Bottle_Pocket',
              'Pouch_Sleeve',
              'PocketR',
              'PocketL',
            ],
            if (straps) ...[
              'Strap_L',
              'Strap_R',
              'Strap_Left',
              'Strap_Right',
              'Handle',
              'Closure',
            ],
          },
          texelsPerUnit: 820,
          upright: true,
        ),
      );
    }
    final zip = d.pocket == 'Túi khóa kéo';
    return _finishUV.putIfAbsent(
      '${d.material}-$zip',
      () => _weaveCoordinates(
        parts: {
          'Body',
          'Bottom',
          'Front_Pocket',
          'Pouch_Sleeve',
          'Front',
          if (zip) 'PocketR',
        },
        texelsPerUnit: d.material == 'Da PU' ? 1280.0 : 1970.0,
      ),
    );
  }

  Float32List _weaveCoordinates({
    Set<String> parts = fabricParts,
    double texelsPerUnit = 2050.0,
    bool upright = false,
  }) {
    final length = vertices.length ~/ 3;
    final uv = Float32List(length)..fillRange(0, length, 5.5);
    for (final name in parts) {
      final range = ranges[name] as List?;
      if (range == null) continue;
      final first = range[0] as int;
      final end = first + (range[1] as int);
      for (var i = first; i < end; i++) {
        final x = vertices[6 * i],
            y = vertices[6 * i + 1],
            z = vertices[6 * i + 2];
        // Wrap the front panel around both flanks without a center seam.
        final side = (x / .19).clamp(-1.0, 1.0);
        final u = switch (name) {
          'PocketR' || 'PocketL' => y,
          'Pouch_Sleeve' || 'Bottle_Pocket' =>
            y + ((y + .125) / .07).clamp(-1.0, 1.0) * (.32 - x),
          'Body' || 'Front' || 'Front_Pocket' => x + side * (y + .26),
          _ => x,
        };

        final v = switch (name) {
          'Bottom' => y - z,
          'Front_Pocket' => z - (y + .3) * ((-.34 - z) / .07).clamp(0.0, 1.0),
          'Bottle_Pocket' => z + (x - .30) * ((-.34 - z) / .07).clamp(0.0, 1.0),
          'Body' => z + (y + .26) * ((z - .21) / .14).clamp(0.0, 1.0),
          _ => z,
        };
        // Cut the cloth slightly on the bias, independent of the camera.
        uv[i * 2] = upright
            ? 256 + u * texelsPerUnit
            : (u * .96 + v * .28) * texelsPerUnit;
        uv[i * 2 + 1] = upright
            ? 256 - v * texelsPerUnit
            : (v * .96 - u * .28) * texelsPerUnit;
      }
    }
    return uv;
  }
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
  static final _case = rootBundle.load('assets/models/front_case.bin');
  static final _models = <String, Future<_Mesh>>{};
  static Future<_Mesh> _meshFor(Design d) {
    final file = switch (d.model) {
      'Urban Patchwork' => 'urban',
      'Cầu lông' => 'badminton',
      'Sunbeam Adventure' => 'sunbeam',
      'Rolltop Wide' => 'wide',
      'Rolltop' => 'Rolltop',
      schoolModel => 'Mint',
      'Thể thao' => 'sport',
      'Mini' => 'mini',
      'Laptop' => 'laptop',
      _ => throw ArgumentError(d.model),
    };
    return _models.putIfAbsent(
      file,
      () async =>
          _Mesh(await rootBundle.load('assets/models/$file.mesh'), await _case),
    );
  }

  static Future<CustomPainter> painterFor(
    Design d,
    double angle, {
    double pitch = 0,
  }) async => _LaptopPainter(
    await _meshFor(d),
    angle,
    pitch,
    d.copy(),
    d.effectiveScale,
    await bagTexture(d.material, d.pattern),
    (await panelImages(d.material, d.sticker, d.pattern)).$2,
  );

  @override
  Widget build(BuildContext context) => FutureBuilder<_Mesh>(
    key: ValueKey(design.model),
    future: _meshFor(design),
    builder: (context, s) {
      if (s.hasError) return fallback;
      if (!s.hasData) return const Center(child: Icon(Icons.hourglass_empty));
      return FutureBuilder<PanelImages>(
        key: ValueKey((design.material, design.pattern, design.sticker)),
        future: panelImages(design.material, design.sticker, design.pattern),
        builder: (_, tile) => CustomPaint(
          size: Size.infinite,
          painter: _LaptopPainter(
            s.data!,
            angle,
            pitch,
            design.copy(),
            design.effectiveScale,
            tile.data?.$1,
            tile.data?.$2,
          ),
        ),
      );
    },
  );
}

class _LaptopPainter extends CustomPainter {
  _LaptopPainter(
    this.mesh,
    this.angle,
    this.pitch,
    this.d,
    this.scale,
    this.tile,
    this.decal,
  );
  final ui.Image? tile, decal;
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
    final printed = d.pattern != null && tile != null;
    final body = printed ? Colors.white : d.product.colorByName(d.color).color;
    final dark = Color.lerp(body, Colors.black, printed ? .08 : .35)!;
    final accent = d.accentColor == 'Đồng bộ'
        ? (d.mini ? body : dark)
        : accentColorByName(d.accentColor).color;
    final strap = d.strapColor == 'Đồng bộ'
        ? (d.mini ? Color.lerp(body, dark, .35)! : dark)
        : strapColorByName(d.strapColor).color;
    final zip = zipperByName(d.zipper).color;
    const trim = Color(0xff212834);
    final gloss = materialByName(d.material).specular;
    final fp = d.frontPocketScale.clamp(.75, 1.25);

    final active = Uint8List(count);
    final mirror = Uint8List(count);
    void part(
      String name,
      Color tint, {
      bool frontPart = false,
      int side = 0,

      double glossiness = -1,
    }) {
      final sp = (side < 0 ? d.leftScale : d.rightScale).clamp(.75, 1.3);
      final custom = side < 0 ? d.leftTint : d.rightTint;
      if (side != 0 &&
          custom != null &&
          (tint == accent || name == "USB_Port" || name == "USB")) {
        tint = custom == 'Đồng bộ'
            ? Color.lerp(body, Colors.black, .35)!
            : accentColorByName(custom).color;
      }
      final range = mesh.ranges[name] as List?;
      if (range == null) return;
      final first = range[0] as int;
      final end = first + (range[1] as int);
      final spec = glossiness < 0 ? gloss : glossiness;
      final matte =
          (d.material == 'Canvas' ||
              d.material == 'Nhung tăm' ||
              d.material == 'Da lộn') &&
          _Mesh.fabricParts.contains(name);
      // Soften direct light on canvas without dulling the zipper or hardware.
      final diffuse = matte ? .55 : .67;
      final highlight = matte ? 3.0 : 18 + spec * 95;
      final pendant = name.startsWith('Pendant') ? CharmMesh(d.charmId) : null;
      final baseColor = tint.toARGB32();
      final flip = side != 0 && d.swapSides;
      final slot = side == 1 ? d.pocketPos : d.leftPocketPos;
      final height = switch (slot) {
        'Trên' => .096,
        'Giữa' => -.079,
        _ => -.236,
      };
      // Painter sorting uses triangle centers. Bias overlapping fabric toward
      // the viewer only on the side where it is sewn to the backpack.
      final miniShell =
          (d.mini || d.imported) &&
          const {
            'Body',
            'Bottom',
            'Front_Pocket',
            'BackPanel',
            'Handle',
            'Strap_Left',
            'Strap_Right',
            'Closure',
            'Buckle',
            'Hardware',
            'Zipper_Front',
            'Zipper_Left',
            'Zipper_Right',
          }.contains(name);
      final depthBias = name == 'Closure'
          ? .008 * c
          : name == 'Buckle' || name == 'Hardware'
          ? .012 * c
          : miniShell || (!d.sport && !d.mini)
          ? 0.0
          : switch (name) {
              'Front_Pocket' => .058 * c,
              'Reflective_Strip' ||
              'BasicRoll' ||
              'ExtraRoll' ||
              'VerticalRoll' => .072 * c,
              'Pouch_Binding' => .012 * sp * (flip ? s : -s),
              'Pouch_Tape' ||
              'Pouch_Teeth' ||
              'Pouch_Chain' ||
              'Pouch_Slider' ||
              'Pouch_Tab' => .006 * sp * (flip ? s : -s),
              'Bottle_Pocket' => (d.mini ? .065 : .042) * (flip ? s : -s),
              _ => 0.0,
            };
      for (int i = first; i < end; i++) {
        active[i] = 1;
        final j = i * 6;
        double x = v[j], y = v[j + 1], h = v[j + 2];
        // The sport model has its mesh pocket on the right in Blender.
        if (name == 'Mesh_Pocket') {
          x = -x;
          mirror[i] = 1;
        }
        // Keep the separate fabrics clear of the shell after simplification.
        if (d.sport) {
          if (frontPart || name == 'Zipper_Vertical') y -= .012;
          if (name == 'Bottle_Pocket') x += .007;
          // Ease the lower pocket edges into the shell above the rounded base.
          if (name == 'Front_Pocket' || name == 'Bottle_Pocket') {
            final edge = ((-.32 - h) / .095).clamp(0.0, 1.0);
            h += .036 * edge * edge;
          }
          if (name == 'Water_Bottle') x = .264 + (x - .294) * .64;
        }
        if (d.mini) {
          if (name == 'Water_Bottle') {
            x = .337 + (x - .373) * .47;
            y = -.073 + (y + .073) * .75;
          }
          if (name == 'USB_Port') x += .038;
          if (name == 'Keychain') {
            if (d.charmPos == 'Đỉnh') {
              y += .28;
            } else {
              x += .045 * (1 - fp);
              y -= .018;
            }
          }
          if (name == 'Zipper_Multiple' && y < -.17) y += .016;
        }
        // Apply the same displacement to both copies of each seam vertex.
        if (miniShell || (d.mini && frontPart)) {
          final t = ((-y - .123) / .112).clamp(0.0, 1.0);
          h += d.frontShift * .026 * t * t * (3 - 2 * t);
          final delta = (fp - 1) * t * t * (3 - 2 * t);
          x += x * delta * (fp > 1 ? .34 : .68);
          h +=
              delta *
              (h + .415).clamp(0.0, 1.0) *
              ((.32 - h) / .21).clamp(0.0, 1.0) *
              .82;
        } else if (frontPart) {
          x *= fp;
          h = (h + .197) * fp - .197 + d.frontShift * .026;
        }
        if (side != 0) {
          // Keep the pouch sewn to the Sport shell as its size changes.
          final anchor = d.mini
              ? side * .327
              : name.startsWith('Pouch_')
              ? .245
              : side * .3;
          x = anchor + (x - anchor) * sp;
          if (d.mini) {
            // Follow the narrower shoulders when moving an attachment up.
            x -= side * (height + .236) * .134;
          }
          final centerY = d.mini ? -.073 : -.125;
          y = (y - centerY) * sp + centerY;
          h = (h + .236) * sp + height;
          if (flip) {
            x = -x;
            mirror[i] ^= 1;
          }
        }
        if (miniShell && y > .14) {
          final weight = ((y - .14) / .07).clamp(0.0, 1.0);
          x += (x - (x > 0 ? .19 : -.19)) * (d.strapWidthScale - 1) * weight;
        } else if (!d.mini && !d.imported && name.startsWith('Strap')) {
          final center = d.sport
              ? (name == 'Strap_Right' ? .143 : -.145)
              : (name == 'Strap_R' ? .197 : -.197);
          final weight = ((y - .055) / .1).clamp(0, 1);
          x += (x - center) * (d.strapWidthScale - 1) * weight;
        }

        final rgb = pendant == null ? baseColor : pendant.colors[i - first];
        if (pendant != null) {
          final top = d.charmPos == 'Đỉnh';
          x += top ? 0 : (d.charmPos == 'Phải' ? 1 : -1) * .161 * fp;
          y -= top ? .31 : (d.sport ? .353 : .392);
          h += top
              ? .39
              : ((d.sport ? .215 : .143) * fp - .197 + d.frontShift * .026);
        }

        if (name == 'Rain' || name == 'Rain_Cover') {
          x *= (d.pocket == 'Không gắn' && d.leftPocket == 'Không gắn')
              ? .84
              : 1 + .24 * (sp - 1);
        }
        if (name == 'CaseL' || name == 'CaseR') {
          final above = d.casePosition == 'Trên';
          h += above ? .115 : -.215;
          y -= above ? mesh.upperDepth : mesh.lowerDepth;
        }
        final z = -s * x - c * y;
        pos[i * 2] = k * (c * x - s * y);
        pos[i * 2 + 1] = k * (st * z - ct * h);
        depth[i] = ct * (z + depthBias) + st * h;
        final normalX = mirror[i] != 0 ? -v[j + 3] : v[j + 3];
        final nx = c * normalX - s * v[j + 4], nz = -s * normalX - c * v[j + 4];
        final ny = ct * v[j + 5] - st * nz, facing = ct * nz + st * v[j + 5];
        final light =
            .48 + diffuse * math.max(0.0, -.48 * nx + .64 * ny + .6 * facing);
        final shine =
            6 +
            highlight *
                math.pow(
                  math.max(0.0, -.27 * nx + .36 * ny + .89 * facing),
                  9 + spec * 16,
                );
        int channel(int shift) =>
            (((rgb >> shift) & 255) * light + shine).round().clamp(0, 255);
        colors[i] =
            ((name == 'Rain' || name == 'Rain_Cover')
                ? 0x98000000
                : 0xff000000) |
            (channel(16) << 16) |
            (channel(8) << 8) |
            channel(0);
      }
    }

    part('Body', body);
    if (d.casePosition != 'Không gắn') {
      part('CaseL', accent);
      part('CaseR', accent);
    }
    if (d.charm) {
      part('Pendant${d.charmId}', Colors.white);
    }
    if (!d.mini) {
      if (d.zipperLayout != 'Dọc nhanh' &&
          !(d.imported && d.zipperLayout == 'Cơ bản')) {
        part('BasicRoll', zip, frontPart: true, glossiness: .7);
      }
      if (['Hai tầng', 'Đa ngăn'].contains(d.zipperLayout)) {
        part('ExtraRoll', zip, frontPart: d.sport || d.imported, glossiness: .7);
      }
      if (['Dọc nhanh', 'Đa ngăn'].contains(d.zipperLayout)) {
        part('VerticalRoll', zip, frontPart: true, glossiness: .7);
      }
    }
    if (d.sport || d.mini || d.imported) {
      part('Bottom', body);
      part('BackPanel', body);
      for (final name in ['Handle', 'Strap_Left', 'Strap_Right']) {
        part(name, strap);
      }
      part('Front_Pocket', accent, frontPart: true);
      part('Closure', strap);
      part('Buckle', zip, glossiness: .7);
      part('Hardware', zip, glossiness: .7);
      if (d.mini) {
        part('Zipper_Left', zip, glossiness: .7);
        part('Zipper_Right', zip, glossiness: .7);
        part('Zipper_Front', zip, frontPart: true, glossiness: .7);
        if (d.zipperLayout != 'Cơ bản') {
          part(
            switch (d.zipperLayout) {
              'Hai tầng' => 'Zipper_Double',
              'Dọc nhanh' => 'Zipper_Vertical',
              'Đa ngăn' => 'Zipper_Multiple',
              _ => 'Zipper_Basic',
            },
            zip,
            glossiness: .7,
          );
        }
      }
      if (d.pocket == 'Túi bình nước' || d.pocket == miniSidePocket.name) {
        part('Bottle_Pocket', accent, side: 1);
        if (d.waterBottle) {
          part('Water_Bottle', const Color(0xff5396af), side: 1);
        }
      } else if (d.pocket == 'Túi khóa kéo') {
        part('Pouch_Sleeve', accent, side: 1);
        part('Pouch_Binding', trim, side: 1);
        part('Pouch_Tape', trim, side: 1);
        for (final piece in ['Teeth', 'Chain', 'Slider']) {
          part('Pouch_$piece', zip, side: 1, glossiness: .7);
        }
        part('Pouch_Tab', const Color(0xff845539), side: 1);
      }
      if (d.leftPocket == 'Túi lưới') part('Mesh_Pocket', accent, side: -1);
      if (d.leftPocket == 'Cổng sạc USB') part('USB_Port', trim, side: -1);
      if (d.reflective) {
        part(
          'Reflective_Strip',
          const Color(0xffeff5fa),
          frontPart: true,
          glossiness: 1,
        );
      }
      if (d.chestStrap) part('Chest_Strap', strap);
      if (d.backZip) part('Hidden_Zipper', zip);
      if (d.rainCover) part('Rain_Cover', const Color(0xff5991b1));
    } else {
      part('TopPull', zip, glossiness: .7);
      for (final name in ['Handle', 'Strap_L', 'Strap_R']) {
        part(name, strap);
      }
      part('Front', accent, frontPart: true);
      part('Label', const Color(0xffd2b994));
      if (d.reflective) {
        part(
          'Reflect',
          const Color(0xffedf2f7),
          frontPart: true,
          glossiness: 1,
        );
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
      if (d.rainCover) {
        part('Rain', const Color(0xff5991b1), glossiness: .55);
      }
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
    final woven = d.material == 'Canvas' && !printed;
    final fabric = woven
        ? canvasWeave(k)
        : tile == null
        ? null
        : finishShader(tile!, mirrored: d.customFabric);
    final geometry = ui.Vertices.raw(
      ui.VertexMode.triangles,
      pos,
      textureCoordinates: woven
          ? mesh.weaveUV
          : fabric != null
          ? mesh.finishUV(d)
          : null,
      colors: colors,
      indices: indices,
    );
    final paint = Paint()..color = Colors.white;
    if (fabric != null) paint.shader = fabric;
    canvas.drawVertices(
      geometry,
      fabric != null ? BlendMode.modulate : BlendMode.dst,
      paint,
    );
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
        d.mini
            ? -.231
            : d.sport
            ? -.266
            : -.304,
        d.sport ? .102 : .181,
        .17,
        .054,
        monogramColorByName(d.monogramColor).color,
      );
      if (decal != null) {
        final x = -.066 * fp,
            y = d.mini
                ? -.29
                : d.sport
                ? -.314
                : -.35,
            h = -.197 + d.frontShift * .026;
        canvas.save();
        canvas.translate(
          k * (c * x - s * y),
          k * (st * (-s * x - c * y) - ct * h),
        );
        canvas.skew(0, -s * st / c);
        canvas.scale(c, ct);
        drawDecal(canvas, decal!, k * .135 * fp);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_LaptopPainter old) =>
      old.decal != decal ||
      old.tile != tile ||
      old.angle != angle ||
      old.pitch != pitch ||
      !d.sameConfig(old.d) ||
      old.scale != scale;
}
