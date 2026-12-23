import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:custom_backpack_designer/design.dart';
import 'package:custom_backpack_designer/editor.dart';
import 'package:custom_backpack_designer/studio_fabric.dart';
import 'package:custom_backpack_designer/studio_preview.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('School body, accent and straps follow the selected dye', () {
    final d = Design(schoolModel, color: 'Cát');
    final data = jsonDecode(StudioPreview.encode(d, 0, 0))['design'];
    expect(data['accent'], data['body']);
    expect(data['straps'], data['body']);
    for (final p in catalogProducts) {
      final camo = Design(p.id, color: 'Rằn ri');
      expect(camo.copy().pattern, 'camo');
      expect(camo.total, p.basePrice);
    }
  });
  testWidgets('Each print works with every finish', (tester) async {
    await tester.runAsync(() async {
      const dir = String.fromEnvironment('SHOTS');
      for (final color in defaultColors.where((c) => c.pattern != null)) {
        final seen = <int>{};
        for (final finish in defaultMaterials) {
          final d = Design('Mini', color: color.name, material: finish.name);
          final painter = await exportPainter(d, -.45);
          final recorder = ui.PictureRecorder();
          painter.paint(ui.Canvas(recorder), const ui.Size.square(320));
          final picture = recorder.endRecording();
          final image = await picture.toImage(320, 320);
          final png = (await image.toByteData(format: ui.ImageByteFormat.png))!
              .buffer
              .asUint8List();
          seen.add(Object.hashAll(png));
          if (dir.isNotEmpty) {
            File('$dir/${finish.name}-${d.pattern}.png').writeAsBytesSync(png);
          }
          image.dispose();
          picture.dispose();
        }
        expect(seen, hasLength(defaultMaterials.length));
      }
    });
  });
  for (final fabric in ['Nhung tăm', 'Da lộn']) {
    testWidgets('Printed fabrics and $fabric work across the catalog', (
      tester,
    ) async {
      await tester.runAsync(() async {
        const dir = String.fromEnvironment('SHOTS');
        for (final product in catalogProducts) {
          final prints = product.supportedColors.where(
            (c) => c.pattern != null,
          );
          expect(prints, hasLength(6));
          final seen = <int>{};
          final bridge = StudioFabric();
          for (final color in ['Kem', 'Navy', ...prints.map((p) => p.name)]) {
            final d = Design(product.id, color: color, material: fabric);
            expect(d.copy().material, fabric);
            expect(d.customFabric, isTrue);
            expect(d.copy().sameConfig(d), isTrue);
            expect(d.total, product.basePrice);
            if (d.hasStudio) {
              final payload = StudioPreview.encode(d, -.45, 0);
              final message = jsonDecode(await bridge.prepare(payload));
              if (dir.isNotEmpty && d.pattern == 'camo') {
                File('$dir/${d.schoolAsset ?? "index"}-fabric.json')
                    .writeAsStringSync(jsonEncode(message));
              }
              if (d.pattern != null) expect(message['plainPng'], isNotEmpty);
              // Switching solid dye reuses the same neutral texture.
              expect(
                message['fabricPng'],
                color == 'Navy' ? isNull : isNotEmpty,
              );
              expect(await bridge.prepare(payload), payload);
            }
            final recorder = ui.PictureRecorder();
            final painter = await exportPainter(d, -.45);
            painter.paint(ui.Canvas(recorder), const ui.Size.square(320));
            final picture = recorder.endRecording();
            final image = await picture.toImage(320, 320);
            final png = (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!.buffer.asUint8List();
            seen.add(Object.hashAll(png));
            if (dir.isNotEmpty && !d.hasStudio) {
              File('$dir/${product.id}-$fabric-${d.pattern ?? color}.png')
                  .writeAsBytesSync(png);
            }
            image.dispose();
            picture.dispose();
          }
          expect(seen, hasLength(8), reason: product.id);
        }
      });
    });
  }
}
