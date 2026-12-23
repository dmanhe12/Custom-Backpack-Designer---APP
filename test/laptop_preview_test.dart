import 'dart:io';

import 'package:flutter/services.dart';

import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:custom_backpack_designer/preview.dart';
import 'package:custom_backpack_designer/design.dart';

void main() {
  test('Legacy sport fabric uses Canvas without changing the color', () {
    final saved = Design('Thể thao', color: 'Navy').toJson()
      ..['material'] = 'Canvas dệt thô';
    final restored = Design.fromJson(saved);
    expect(restored.material, 'Canvas');
    expect(restored.color, 'Navy');
    expect(
      defaultMaterials.map((m) => m.name),
      isNot(contains('Canvas dệt thô')),
    );
  });

  for (final model in ['Laptop', 'Thể thao', 'Mini']) {
    testWidgets(
      '$model mesh loads and responds to saved options and camera changes',
      (t) async {
        const font = String.fromEnvironment('PREVIEW_FONT');
        if (font.isNotEmpty) {
          await t.runAsync(() async {
            final loader = FontLoader('Ahem')
              ..addFont(
                Future.value(
                  ByteData.sublistView(File(font).readAsBytesSync()),
                ),
              );
            await loader.load();
          });
        }
        final key = GlobalKey();
        var d = Design(
          model,
          accentColor: 'Gạch',
          strapColor: 'Kem',
          pocket: 'Túi bình nước',
          waterBottle: true,
          leftPocket: 'Cổng sạc USB',
          monogram: 'MESHY',
          charm: true,
          reflective: true,
          sticker: 'Ngôi sao',
          chestStrap: true,
          backZip: true,
        );
        final photos = <int>{};
        final angles = [
          0.0,
          -.74,
          3.14,
          1.57,
          -.74,
          -.74,
          -.74,
          if (d.mini) -.45,
          if (d.sport) ...[-1.5708, 1.5708, -1.14, 1.14, -1.5708, 1.5708],
          if (d.sport) ...[-1.5708, 1.5708, -.8, -1.5708, -1.5708],
          if (d.sport) ...[
            -.42,
            -.42,
            -.42,
            -1.57,
            -.42,
            -1.57,
            -.38,
            -.38,
            -.85,
          ],
        ];
        for (int i = 0; i < angles.length; i++) {
          final angle = angles[i];
          if (i == 7 && d.mini) {
            d = Design('Mini');
          } else if (i == 7) {
            d.swapSides = false;
            d.zipperLayout = 'Cơ bản';
            d.charm = d.backZip = d.chestStrap = false;
            d.frontPocketScale = 1;
          }
          if (i == 11) {
            d.pocket = 'Túi bình nước';
            d.leftPocket = 'Túi lưới';
          }
          if (i == 13) {
            d.pocket = 'Túi khóa kéo';
            d.leftPocket = 'Không gắn';
          }
          if (i == 14) {
            d.swapSides = true;
            d.pocketPos = 'Trên';
            d.sidePocketScale = .75;
          }
          if (i == 15) {
            d.swapSides = false;
            d.pocketPos = 'Giữa';
            d.sidePocketScale = 1.3;
          }
          if (i == 17) d.zipper = 'Bạc';
          if (i == 18) {
            d.color = 'Kem';
            d.accentColor = d.strapColor = 'Đồng bộ';
            d.monogram = '';
            d.reflective = false;
            d.sticker = 'Không gắn';
            d.sidePocketScale = 1;
          }
          if (i == 19) {
            final price = d.total;
            d.material = 'Chống nước';
            expect(d.copy().material, 'Chống nước');
            expect(d.color, 'Kem');
            expect(d.total, price + materialByName(d.material).surcharge);
          }
          if (i == 20) {
            d.color = 'Navy';
            expect(d.copy().material, 'Chống nước');
          }
          if (i == 22) {
            d.material = 'Canvas';
            expect(d.copy().color, 'Navy');
            expect(d.copy().material, Design(model).material);
          }
          if (i == 24) {
            d.color = 'Kem';
            d.accentColor = 'Cát';
            d.pocket = 'Túi bình nước';
            d.pocketPos = 'Dưới';
          }
          if (i == 25) d.frontPocketScale = .9;
          if (i == 4) {
            d.pocket = 'Túi khóa kéo';
            d.waterBottle = false;
            d.leftPocket = 'Túi lưới';
            d.swapSides = true;
            d.zipperLayout = 'Đa ngăn';
            d.frontPocketScale = .8;
            d.strapWidthScale = 1.3;
          }
          if (i == 5) {
            d.rainCover = true;
          }
          if (i == 6) {
            d.rainCover = false;
            d.leftPocket = 'Không gắn';
            d.pocket = 'Không gắn';
            d.color = 'Rêu';
          }
          await t.pumpWidget(
            Directionality(
              textDirection: TextDirection.ltr,
              child: Center(
                child: RepaintBoundary(
                  key: key,
                  child: SizedBox(
                    width: i >= 18 ? 560 : 360,
                    height: i >= 18 ? 560 : 360,
                    child: ColoredBox(
                      color: Colors.white,
                      child: BagPreview(
                        Design.fromJson(d.toJson()),
                        angle,
                        pitch: i >= 24 ? -.53 : 0,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          for (
            int n = 0;
            n < 40 &&
                find.byType(CircularProgressIndicator).evaluate().isNotEmpty;
            n++
          ) {
            await t.runAsync(
              () async => Future.delayed(const Duration(milliseconds: 25)),
            );
            await t.pump();
          }
          expect(find.byType(CircularProgressIndicator), findsNothing);
          expect(
            find.byWidgetPredicate(
              (w) => w is CustomPaint && w.painter is BagPainter,
            ),
            findsNothing,
          );
          await t.runAsync(() async {
            final im =
                await (key.currentContext!.findRenderObject()
                        as RenderRepaintBoundary)
                    .toImage(
                      pixelRatio: i >= 18
                          ? const int.fromEnvironment(
                              'WEAVE_ZOOM',
                              defaultValue: 1,
                            ).toDouble()
                          : 1,
                    );
            if (i == 24) {
              // The sand-colored pocket should meet the cream base along
              // a continuous edge, even when viewed from underneath.
              final pixels = (await im.toByteData())!;
              final scale = im.width ~/ 560;
              int? previous;
              for (var x = 180 * scale; x < 305 * scale; x++) {
                var y = 425 * scale;
                while (y > 350 * scale) {
                  final k = (y * im.width + x) * 4;
                  if (pixels.getUint8(k + 2) < .77 * pixels.getUint8(k)) break;
                  y--;
                }
                expect(y, greaterThan(350 * scale));
                if (previous != null) {
                  expect((y - previous).abs(), lessThanOrEqualTo(2));
                }
                previous = y;
              }
            }
            if (d.sport && (i == 7 || i == 8)) {
              // Across the old pocket cut the bare fabric should shade smoothly.
              final pixels = (await im.toByteData())!;
              final centerX = i == 7 ? 148 : 212;
              for (var x = centerX - 12; x <= centerX + 12; x++) {
                int green(int y) => pixels.getUint8((y * im.width + x) * 4 + 1);
                for (var y = 201; y <= 288; y++) {
                  expect(
                    (green(y) - green(y - 1)).abs(),
                    lessThan(10),
                    reason: 'Visible pocket seam at ($x, $y) on view $i',
                  );
                }
              }
            }
            final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
            final png = bytes!.buffer.asUint8List();
            photos.add(Object.hashAll(png));
            const dir = String.fromEnvironment('SHOTS');
            if (dir.isNotEmpty) {
              File(
                '$dir/${d.mini
                    ? 'mini'
                    : d.laptop
                    ? 'view'
                    : 'sport'}$i.png',
              ).writeAsBytesSync(png);
            }
            im.dispose();
          });
        }
        expect(photos.length, angles.length);
      },
    );
  }
}
