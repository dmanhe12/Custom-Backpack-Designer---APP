import 'dart:convert';
import 'dart:typed_data';

import 'charm_data.dart';

class CharmMesh {
  CharmMesh._(Uint8List bytes) {
    final count = ByteData.sublistView(bytes).getUint32(0, Endian.little);
    final xyz = Int16List.sublistView(bytes, 4, 4 + 6 * count);
    final rgb = Uint8List.sublistView(bytes, 4 + 6 * count, 4 + 9 * count);
    final normals = Int8List.sublistView(bytes, 4 + 9 * count, 4 + 12 * count);
    points = Float32List.fromList([for (final n in xyz) n / 30000]);
    normal = Float32List.fromList([for (final n in normals) n / 127]);
    colors = Uint32List.fromList([
      for (int i = 0; i < rgb.length; i += 3)
        0xff000000 | (rgb[i] << 16) | (rgb[i + 1] << 8) | rgb[i + 2],
    ]);
    indices = Uint16List.sublistView(bytes, 4 + 12 * count);
  }
  late final Float32List points, normal;
  late final Uint32List colors;
  late final Uint16List indices;
  static final _cache = <int, CharmMesh>{};
  factory CharmMesh(int id) =>
      _cache.putIfAbsent(id, () => CharmMesh._(base64Decode(charmData[id])));
}
