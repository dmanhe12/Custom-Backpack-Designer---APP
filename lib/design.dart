import 'package:material_ui/material_ui.dart';

import 'catalog_data.dart';
import 'pricing.dart';

export 'catalog_data.dart';
export 'pricing.dart';

const pocketTypes = [
  'Ngăn laptop',
  'Tài liệu',
  'Túi lưới',
  'Túi khóa kéo',
  'Ống bút',
  'Điện thoại',
];
// Coordinates are fractions of one panel's usable lining.
typedef InnerPocket = ({int type, int side, Rect rect});
const defaultInterior = <InnerPocket>[
  (type: 0, side: 0, rect: Rect.fromLTWH(.01, .01, .98, .98)),
  (type: 1, side: 1, rect: Rect.fromLTWH(0, 0, .70, .74)),
  (type: 2, side: 1, rect: Rect.fromLTWH(0, .75, .345, .25)),
  (type: 3, side: 1, rect: Rect.fromLTWH(.35, .75, .345, .25)),
  (type: 4, side: 1, rect: Rect.fromLTWH(.70, 0, .30, .49)),
  (type: 5, side: 1, rect: Rect.fromLTWH(.70, .50, .30, .49)),
];

// Estimated usable lining in cm until measured dimensions are available.
class PocketGuide {
  final Size panel;
  PocketGuide(int liters)
    : panel = liters < 16
          ? const Size(26, 36)
          : liters < 23
          ? const Size(30, 42)
          : const Size(33, 46);
  static const profiles = <int, List<(double, double, String)>>{
    0: [
      (22, 31, 'Laptop 13″'),
      (23, 33, 'Laptop 14″'),
      (25, 37, 'Laptop 15,6″'),
      (26, 38, 'Laptop 16″'),
    ],
    1: [(18, 25.5, 'B5'), (21.5, 30.2, 'A4')],
    4: [(4, 16, 'Bút 15 cm')],
    5: [(7.8, 16, 'Điện thoại 6,1″'), (8.4, 17.2, 'Điện thoại 6,7″')],
  };
  Size minimum(int t) {
    final spec = profiles[t]?.first;
    if (spec == null) return const Size(.25, .25);
    return Size(
      (spec.$1 / panel.width).clamp(.25, 1.0).toDouble(),
      (spec.$2 / panel.height).clamp(.25, 1.0).toDouble(),
    );
  }

  String label(int t, Size size) {
    final w = size.width * panel.width, h = size.height * panel.height;
    final options = profiles[t];
    if (options == null) return pocketTypes[t];
    for (final spec in options.reversed) {
      if (w + 1e-6 >= spec.$1 && h + 1e-6 >= spec.$2) return spec.$3;
    }
    return 'Chưa đủ cho ' + options.first.$3;
  }

  Size enforce(int t, Size size) {
    final m = minimum(t);
    return Size(
      size.width.clamp(m.width, 1.0).toDouble(),
      size.height.clamp(m.height, 1.0).toDouble(),
    );
  }

  InnerPocket normalize(InnerPocket p) {
    final r = p.rect;
    final size = enforce(p.type, r.size);
    return (
      type: p.type,
      side: p.side,
      rect:
          Offset(
            r.left.clamp(0.0, 1 - size.width).toDouble(),
            r.top.clamp(0.0, 1 - size.height).toDouble(),
          ) &
          size,
    );
  }
}

List<List<num>> encodeInterior(List<InnerPocket> items) => [
  for (final p in items)
    [p.type, p.side, p.rect.left, p.rect.top, p.rect.width, p.rect.height],
];
List<InnerPocket> readInterior(dynamic value) {
  if (value is! List) return defaultInterior;
  final result = <InnerPocket>[];
  if ((value.length == 4 || value.length == 6) &&
      value.every((v) => v is! List)) {
    for (int i = 0; i < value.length; i++) {
      final t = value[i];
      if (t == -1) continue;
      final d = defaultInterior[const [1, 4, 2, 5, 0, 3][i]];
      result.add((
        type: t is int && t >= 0 && t < pocketTypes.length ? t : d.type,
        side: d.side,
        rect: d.rect,
      ));
    }
  } else {
    for (final v in value) {
      if (v is! List ||
          v.length != 6 ||
          !v.every((x) => x is num && x.isFinite))
        continue;
      final t = v[0], side = v[1];
      if (t is! int ||
          t < 0 ||
          t >= pocketTypes.length ||
          side is! int ||
          side < 0 ||
          side > 1)
        continue;
      final r = Rect.fromLTWH(
        v[2].toDouble(),
        v[3].toDouble(),
        v[4].toDouble(),
        v[5].toDouble(),
      );
      if (r.left >= 0 &&
          r.top >= 0 &&
          r.width >= .15 &&
          r.height >= .09 &&
          r.right <= 1.000001 &&
          r.bottom <= 1.000001)
        result.add((type: t, side: side, rect: r));
    }
  }
  return List.unmodifiable(result);
}

final Map<String, Color> colors = {
  for (final c in schoolColors) c.name: c.color,
};

final Map<String, int> pockets = {
  for (final p in defaultPockets) p.name: p.surcharge,
};

String money(int value) {
  final sign = value < 0 ? '-' : '';
  final absText = value.abs().toString().replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (m) => '${m[1]}.',
  );
  return '$sign$absText đ';
}

const charmNames = [
  'Blueberry Kitty',
  'Tamagotchi',
  'Starry Teddy',
  'Starry Clip',
];
int readCharmId(Object? value) =>
    value is int && value >= 0 && value < charmNames.length ? value : 0;

class Design {
  Design(
    String model, {
    this.name = '',
    this.id = '',
    this.size = 'M',
    double? sizeScale,
    this.lining = 'Kem',
    this.sleeve = false,
    this.innerZip = false,
    this.casePosition = 'Không gắn',
    this.frontPosition = 'Giữa',
    this.frontPocketScale = 1.0,
    this.frontPocket = false,
    this.leftTint,
    this.rightTint,
    this.leftPocketScale,
    this.rightPocketScale,
    this.sidePocketScale = 1.0,
    this.strapWidthScale = 1.0,
    String? color,
    this.accentColor = 'Đồng bộ',
    this.strapColor = 'Đồng bộ',
    String zipper = defaultZipper,
    this.zipperLayout = 'Cơ bản',
    String material = 'Canvas',
    this.pocket = 'Không gắn',
    this.pocketPos = 'Dưới',
    this.leftPocket = 'Không gắn',
    this.leftPocketPos = 'Dưới',
    this.swapSides = false,
    this.charm = false,
    List<InnerPocket> interior = defaultInterior,
    this.charmId = 0,
    this.charmPos = 'Trái',
    this.waterBottle = false,
    this.rainCover = false,
    this.reflective = false,
    this.chestStrap = false,
    this.backZip = false,
    this.sticker = 'Không gắn',
    this.monogram = '',
    this.monogramColor = 'Nâu đậm',
  }) : _interior = interior,
       model = canonicalModel(model),
       zipper = zipperByName(zipper).name,
       material = material == 'Canvas dệt thô' ? 'Canvas' : material,
       color =
           color ??
           (model == 'Pale Trail' ? 'Cát' : productById(model).defaultColor),
       sizeScale = sizeScale ?? sizeByName(size).scale {
    if (mini) {
      // Older drafts used the bottle pocket name and allowed both sides.
      pocket = pocket == 'Túi bình nước' || pocket == miniSidePocket.name
          ? miniSidePocket.name
          : 'Không gắn';
      leftPocket = 'Không gắn';
      pocketPos = leftPocketPos = 'Dưới';
      sidePocketScale = 1;
      leftPocketScale = rightPocketScale = null;
      leftTint = rightTint = null;
      swapSides = false;
      waterBottle = false;
    }
  }

  List<InnerPocket> _interior;
  List<InnerPocket> get interior {
    final guide = PocketGuide(liters);
    return List.unmodifiable(_interior.map(guide.normalize));
  }

  set interior(List<InnerPocket> value) => _interior = value;

  String get interiorSummary => interior.isEmpty
      ? 'Trống'
      : [
          for (final p in interior)
            (p.side == 0 ? 'Trái' : 'Phải') +
                ' · ' +
                PocketGuide(liters).label(p.type, p.rect.size) +
                ' ' +
                (p.rect.width * 100).round().toString() +
                '×' +
                (p.rect.height * 100).round().toString() +
                '% @ ' +
                (p.rect.left * 100).round().toString() +
                ',' +
                (p.rect.top * 100).round().toString() +
                '%',
        ].join(' / ');
  int charmId;
  String lining;
  bool sleeve, innerZip;
  String casePosition;
  String frontPosition;
  double get frontShift => switch (frontPosition) {
    'Trên' => 1,
    'Dưới' => -1,
    _ => 0,
  };
  String sideSummary(bool left) {
    final first = left == swapSides;
    final type = first ? pocket : leftPocket;
    if (type == 'Không gắn') return type;
    return '$type · ${first ? pocketPos : leftPocketPos} · ${first ? rightColor : leftColor} · ${((first ? rightScale : leftScale) * 100).round()}%';
  }

  String? leftTint, rightTint;
  double? leftPocketScale, rightPocketScale;
  String get leftColor => leftTint ?? accentColor;
  String get rightColor => rightTint ?? accentColor;
  double get leftScale => leftPocketScale ?? sidePocketScale;
  double get rightScale => rightPocketScale ?? sidePocketScale;
  final String model;
  String name, id, size, color, accentColor, strapColor, zipper, zipperLayout;
  String material, pocket, pocketPos, leftPocket, leftPocketPos, charmPos;
  String sticker, monogram, monogramColor;
  double sizeScale, frontPocketScale, sidePocketScale, strapWidthScale;
  bool frontPocket;
  bool swapSides,
      charm,
      waterBottle,
      rainCover,
      reflective,
      chestStrap,
      backZip;

  BackpackProduct get product => productById(model);
  String? get pattern => product.colorByName(color).pattern;
  bool get customFabric =>
      pattern != null || material == 'Nhung tăm' || material == 'Da lộn';
  bool get mini => model == 'Mini';
  String get pocketChoice => pocket == miniSidePocket.name ? 'Có' : 'Không';
  String get pocketSummary => mini ? 'Túi hông: $pocketChoice' : pocket;
  bool get imported => !laptop && !sport && !mini;
  bool get sport => model == 'Thể thao';
  bool get laptop => model == 'Laptop';
  String? get schoolAsset => model == schoolModel ? 'Mint' : null;
  bool get hasStudio => laptop || model == 'Rolltop' || schoolAsset != null;
  double get effectiveScale => sizeScale.clamp(0.80, 1.20);
  int get liters {
    if (size == 'S' || size == 'M' || size == 'L') {
      final preset = sizeByName(size);
      if ((effectiveScale - preset.scale).abs() < 0.005) {
        return (product.liters + preset.literDelta).clamp(8, 45);
      }
    }
    return (product.liters * effectiveScale).round().clamp(8, 45);
  }

  int get base => product.basePrice;

  PriceBreakdown get priceBreakdown => calculatePrice(this);
  Map<String, int> get charges => priceBreakdown.asMap;
  int get total => priceBreakdown.totalPrice;

  String get accessorySummary {
    final items = <String>[
      if (casePosition != 'Không gắn') 'Cặp túi nhỏ ($casePosition)',
      if (charm) 'Móc khóa ${charmNames[charmId]} ($charmPos)',
      if (waterBottle) 'Bình nước',
      if (rainCover) 'Áo trùm mưa',
      if (reflective) 'Dải phản quang',
      if (chestStrap) 'Đai ngực',
      if (backZip) 'Khóa ẩn lưng',
      if (sticker != 'Không gắn') 'Sticker $sticker',
      if (monogram.trim().isNotEmpty) 'Thêu "${monogram.trim().toUpperCase()}"',
    ];
    return items.isEmpty ? 'Không gắn' : items.join(', ');
  }

  bool sameConfig(Design other) =>
      interior.length == other.interior.length &&
      interior.asMap().entries.every((e) => other.interior[e.key] == e.value) &&
      leftTint == other.leftTint &&
      rightTint == other.rightTint &&
      leftPocketScale == other.leftPocketScale &&
      rightPocketScale == other.rightPocketScale &&
      lining == other.lining &&
      sleeve == other.sleeve &&
      innerZip == other.innerZip &&
      casePosition == other.casePosition &&
      frontPosition == other.frontPosition &&
      model == other.model &&
      frontPocket == other.frontPocket &&
      size == other.size &&
      (sizeScale - other.sizeScale).abs() < 0.001 &&
      (frontPocketScale - other.frontPocketScale).abs() < 0.001 &&
      (sidePocketScale - other.sidePocketScale).abs() < 0.001 &&
      (strapWidthScale - other.strapWidthScale).abs() < 0.001 &&
      color == other.color &&
      accentColor == other.accentColor &&
      strapColor == other.strapColor &&
      zipper == other.zipper &&
      zipperLayout == other.zipperLayout &&
      material == other.material &&
      pocket == other.pocket &&
      pocketPos == other.pocketPos &&
      leftPocket == other.leftPocket &&
      leftPocketPos == other.leftPocketPos &&
      swapSides == other.swapSides &&
      charm == other.charm &&
      (!charm || charmId == other.charmId) &&
      charmPos == other.charmPos &&
      waterBottle == other.waterBottle &&
      rainCover == other.rainCover &&
      reflective == other.reflective &&
      chestStrap == other.chestStrap &&
      backZip == other.backZip &&
      sticker == other.sticker &&
      monogram == other.monogram &&
      monogramColor == other.monogramColor;

  Map<String, dynamic> toJson() => {
    'model': model,
    'name': name,
    'id': id,
    'size': size,
    'sizeScale': sizeScale,
    'lining': lining,
    'sleeve': sleeve,
    'innerZip': innerZip,
    'casePosition': casePosition,
    'frontPosition': frontPosition,
    'frontPocketScale': frontPocketScale,
    'frontPocket': frontPocket,
    'leftTint': leftTint,
    'rightTint': rightTint,
    'leftPocketScale': leftPocketScale,
    'rightPocketScale': rightPocketScale,
    'sidePocketScale': sidePocketScale,
    'strapWidthScale': strapWidthScale,
    'color': color,
    'accentColor': accentColor,
    'strapColor': strapColor,
    'zipper': zipper,
    'zipperLayout': zipperLayout,
    'material': material,
    'pocket': pocket,
    'pocketPos': pocketPos,
    'leftPocket': leftPocket,
    'leftPocketPos': leftPocketPos,
    'swapSides': swapSides,
    'charm': charm,
    'interior': encodeInterior(interior),
    'charmId': charmId,
    'charmPos': charmPos,
    'waterBottle': waterBottle,
    'rainCover': rainCover,
    'reflective': reflective,
    'chestStrap': chestStrap,
    'backZip': backZip,
    'sticker': sticker,
    'monogram': monogram,
    'monogramColor': monogramColor,
  };

  factory Design.fromJson(Map<String, dynamic> m) => Design(
    m['model'] as String,
    name: (m['name'] as String?) ?? '',
    id: (m['id'] as String?) ?? '',
    size: (m['size'] as String?) ?? 'M',
    sizeScale: (m['sizeScale'] as num?)?.toDouble(),
    frontPocket: m['frontPocket'] as bool? ?? true,
    lining: m['lining'] ?? 'Kem',
    sleeve: m['sleeve'] ?? false,
    innerZip: m['innerZip'] ?? false,
    casePosition: m['casePosition'] as String? ?? 'Không gắn',
    frontPosition: m['frontPosition'] as String? ?? 'Giữa',
    frontPocketScale: (m['frontPocketScale'] as num?)?.toDouble() ?? 1.0,
    leftTint: m['leftTint'] as String?,
    rightTint: m['rightTint'] as String?,
    leftPocketScale: (m['leftPocketScale'] as num?)?.toDouble(),
    rightPocketScale: (m['rightPocketScale'] as num?)?.toDouble(),
    sidePocketScale: (m['sidePocketScale'] as num?)?.toDouble() ?? 1.0,
    strapWidthScale: (m['strapWidthScale'] as num?)?.toDouble() ?? 1.0,
    color: m['color'] as String?,
    accentColor: (m['accentColor'] as String?) ?? 'Đồng bộ',
    strapColor: (m['strapColor'] as String?) ?? 'Đồng bộ',
    zipper: (m['zipper'] as String?) ?? defaultZipper,
    zipperLayout: (m['zipperLayout'] as String?) ?? 'Cơ bản',
    material: (m['material'] as String?) ?? 'Canvas',
    pocket: (m['pocket'] as String?) ?? 'Không gắn',
    pocketPos: (m['pocketPos'] as String?) ?? 'Dưới',
    leftPocket: (m['leftPocket'] as String?) ?? 'Không gắn',
    leftPocketPos: (m['leftPocketPos'] as String?) ?? 'Dưới',
    swapSides: (m['swapSides'] as bool?) ?? false,
    interior: readInterior(m["interior"]),
    charmId: readCharmId(m['charmId']),
    charm: (m['charm'] as bool?) ?? false,
    charmPos: (m['charmPos'] as String?) ?? 'Trái',
    waterBottle: (m['waterBottle'] as bool?) ?? false,
    rainCover: (m['rainCover'] as bool?) ?? false,
    reflective: (m['reflective'] as bool?) ?? false,
    chestStrap: (m['chestStrap'] as bool?) ?? false,
    backZip: (m['backZip'] as bool?) ?? false,
    sticker: stickerByName(m['sticker'] as String? ?? '').name,
    monogram: (m['monogram'] as String?) ?? '',
    monogramColor: (m['monogramColor'] as String?) ?? 'Nâu đậm',
  );

  Design copy() => Design.fromJson(toJson());
}
