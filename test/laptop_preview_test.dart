import 'dart:io';

import 'package:flutter/services.dart';

import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:custom_backpack_designer/preview.dart';
import 'package:custom_backpack_designer/design.dart';

void main() {
  for (final model in ['Laptop', 'Thể thao']) {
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
        final d = Design(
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
        for (int i = 0; i < 7; i++) {
          final angle = [0.0, -.74, 3.14, 1.57, -.74, -.74, -.74][i];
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
                    width: 360,
                    height: 360,
                    child: ColoredBox(
                      color: Colors.white,
                      child: BagPreview(Design.fromJson(d.toJson()), angle),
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
                    .toImage();
            final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
            final png = bytes!.buffer.asUint8List();
            photos.add(Object.hashAll(png));
            const dir = String.fromEnvironment('SHOTS');
            if (dir.isNotEmpty) {
              File('$dir/${model == 'Laptop' ? 'view' : 'sport'}$i.png')
                  .writeAsBytesSync(png);
            }
            im.dispose();
          });
        }
        expect(photos.length, 7);
      },
    );
  }
}
