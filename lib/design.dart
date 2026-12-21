import 'package:material_ui/material_ui.dart';

import 'catalog_data.dart';
import 'pricing.dart';

export 'catalog_data.dart';
export 'pricing.dart';

final Map<String, Color> colors = {
  for (final c in defaultColors) c.name: c.color,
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

class Design {
  Design(
    this.model, {
    this.name = '',
    this.id = '',
    this.size = 'M',
    double? sizeScale,
    this.frontPocketScale = 1.0,
    this.sidePocketScale = 1.0,
    this.strapWidthScale = 1.0,
    String? color,
    this.accentColor = 'Đồng bộ',
    this.strapColor = 'Đồng bộ',
    this.zipper = 'Vàng đồng',
    this.zipperLayout = 'Cơ bản',
    this.material = 'Canvas',
    this.pocket = 'Không gắn',
    this.leftPocket = 'Không gắn',
    this.charm = false,
    this.reflective = false,
    this.chestStrap = false,
    this.backZip = false,
    this.monogram = '',
  }) : color = color ?? productById(model).defaultColor,
       sizeScale = sizeScale ?? sizeByName(size).scale;

  final String model;
  String name, id, size, color, accentColor, strapColor, zipper, zipperLayout;
  String material, pocket, leftPocket, monogram;
  double sizeScale, frontPocketScale, sidePocketScale, strapWidthScale;
  bool charm, reflective, chestStrap, backZip;

  BackpackProduct get product => productById(model);
  bool get laptop => model == 'Laptop';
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
      if (charm) 'Móc khóa',
      if (reflective) 'Dải phản quang',
      if (chestStrap) 'Đai ngực',
      if (backZip) 'Khóa ẩn lưng',
      if (monogram.trim().isNotEmpty) 'Thêu "${monogram.trim().toUpperCase()}"',
    ];
    return items.isEmpty ? 'Không gắn' : items.join(', ');
  }

  bool sameConfig(Design other) =>
      model == other.model &&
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
      leftPocket == other.leftPocket &&
      charm == other.charm &&
      reflective == other.reflective &&
      chestStrap == other.chestStrap &&
      backZip == other.backZip &&
      monogram == other.monogram;

  Map<String, dynamic> toJson() => {
    'model': model,
    'name': name,
    'id': id,
    'size': size,
    'sizeScale': sizeScale,
    'frontPocketScale': frontPocketScale,
    'sidePocketScale': sidePocketScale,
    'strapWidthScale': strapWidthScale,
    'color': color,
    'accentColor': accentColor,
    'strapColor': strapColor,
    'zipper': zipper,
    'zipperLayout': zipperLayout,
    'material': material,
    'pocket': pocket,
    'leftPocket': leftPocket,
    'charm': charm,
    'reflective': reflective,
    'chestStrap': chestStrap,
    'backZip': backZip,
    'monogram': monogram,
  };

  factory Design.fromJson(Map<String, dynamic> m) => Design(
    m['model'] as String,
    name: (m['name'] as String?) ?? '',
    id: (m['id'] as String?) ?? '',
    size: (m['size'] as String?) ?? 'M',
    sizeScale: (m['sizeScale'] as num?)?.toDouble(),
    frontPocketScale: (m['frontPocketScale'] as num?)?.toDouble() ?? 1.0,
    sidePocketScale: (m['sidePocketScale'] as num?)?.toDouble() ?? 1.0,
    strapWidthScale: (m['strapWidthScale'] as num?)?.toDouble() ?? 1.0,
    color: m['color'] as String?,
    accentColor: (m['accentColor'] as String?) ?? 'Đồng bộ',
    strapColor: (m['strapColor'] as String?) ?? 'Đồng bộ',
    zipper: (m['zipper'] as String?) ?? 'Vàng đồng',
    zipperLayout: (m['zipperLayout'] as String?) ?? 'Cơ bản',
    material: (m['material'] as String?) ?? 'Canvas',
    pocket: (m['pocket'] as String?) ?? 'Không gắn',
    leftPocket: (m['leftPocket'] as String?) ?? 'Không gắn',
    charm: (m['charm'] as bool?) ?? false,
    reflective: (m['reflective'] as bool?) ?? false,
    chestStrap: (m['chestStrap'] as bool?) ?? false,
    backZip: (m['backZip'] as bool?) ?? false,
    monogram: (m['monogram'] as String?) ?? '',
  );

  Design copy() => Design.fromJson(toJson());
}
