import 'dart:io';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:custom_backpack_designer/design.dart';
import 'package:custom_backpack_designer/showcase.dart';

void main() {
  test('Export the Flutter catalog for MySQL', () {
    final sql = StringBuffer(
      'USE packcraft;\nSET NAMES utf8mb4;\nSTART TRANSACTION;\n',
    );
    String literal(Object? v) {
      if (v == null) return 'NULL';
      if (v is int) return v.toString();
      return "'${v.toString().replaceAll("'", "''")}'";
    }

    void insert(String table, List<Object?> values) {
      sql.writeln(
        "INSERT INTO $table VALUES (${values.map(literal).join(', ')});",
      );
    }

    for (final m in defaultMaterials) {
      insert('materials', [m.name, m.surcharge, m.swatchAsset, m.description]);
    }
    for (final c in schoolColors) {
      insert('colors', [c.name, c.color.toARGB32(), c.pattern, c.surcharge]);
    }
    for (final p in catalogProducts) {
      final display = showcaseDesign(p);
      insert('products', [
        p.id,
        p.name,
        p.category,
        p.liters,
        p.basePrice,
        display.color,
        display.material,
        p.description,
        jsonEncode(p.toJson()),
      ]);
    }
    for (final a in defaultAccessories) {
      insert('accessories', [a.id, a.name, a.slot.name, a.surcharge]);
    }
    for (final s in defaultStickers.where((s) => s.symbol.isNotEmpty)) {
      insert('accessories', [s.symbol, s.name, 'frontLower', s.surcharge]);
    }
    final pockets = <String, PocketOption>{};
    for (final p in catalogProducts) {
      for (final a in [...p.supportedPockets, ...p.supportedLeftPockets]) {
        if (!a.isNone) pockets['${a.slot!.name}.${a.name}'] = a;
      }
    }
    for (final e in pockets.entries) {
      insert('accessories', [
        e.key,
        e.value.name,
        e.value.slot!.name,
        e.value.surcharge,
      ]);
    }
    sql.writeln(
      "COMMIT;\nSELECT COUNT(*) AS packcraft_products FROM products;",
    );
    File('server/seed.sql').writeAsStringSync(sql.toString());
  });
}
