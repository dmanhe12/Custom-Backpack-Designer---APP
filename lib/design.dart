import 'package:material_ui/material_ui.dart';

import 'catalog_data.dart';
import 'pricing.dart';

export 'catalog_data.dart';
export 'pricing.dart';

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
  }) : model = canonicalModel(model),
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

  int charmId;
  String lining;
  bool sleeve, innerZip;
  String get interiorSummary => [
    lining,
    if (sleeve) 'Ngăn đệm',
    if (innerZip) 'Túi khóa kéo',
  ].join(' · ');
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
