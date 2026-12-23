import 'package:material_ui/material_ui.dart';

/// Vị trí gắn túi hoặc phụ kiện trên balo.
/// Dùng chung cho Thành viên 1 (dữ liệu & tính giá) và Thành viên 2 (kiểm tra xung đột 3D).
enum AttachSlot {
  rightSide('Hông phải'),
  leftSide('Hông trái'),
  frontLower('Mặt trước'),
  backPanel('Mặt sau');

  const AttachSlot(this.label);
  final String label;
}

class ColorOption {
  const ColorOption({
    required this.name,
    required this.color,
    this.pattern,
    this.surcharge = 0,
  });

  final String? pattern;
  final String name;
  final Color color;
  final int surcharge;

  Map<String, dynamic> toJson() => {
    'name': name,
    'hex': color.toARGB32(),
    if (pattern != null) 'pattern': pattern,
    'surcharge': surcharge,
  };
}

class MaterialOption {
  const MaterialOption({
    required this.name,
    required this.surcharge,
    required this.specular,
    required this.description,
  });

  final String name;
  final int surcharge;
  final double specular;

  String get swatchAsset => switch (name) {
    'Da lộn' => 'assets/textures/suede.png',
    'Nhung tăm' => 'assets/textures/corduroy.png',
    'Da PU' => 'assets/textures/pu.png',
    'Canvas' => 'assets/textures/canvas.png',
    _ => 'assets/textures/coat.png',
  };
  final String description;

  Map<String, dynamic> toJson() => {
    'name': name,
    'surcharge': surcharge,
    'specular': specular,
    'description': description,
  };
}

class SizeOption {
  const SizeOption({
    required this.name,
    required this.label,
    required this.scale,
    required this.literDelta,
    required this.surcharge,
    required this.description,
  });

  final String name;
  final String label;
  final double scale;
  final int literDelta;
  final int surcharge;
  final String description;

  Map<String, dynamic> toJson() => {
    'name': name,
    'label': label,
    'scale': scale,
    'literDelta': literDelta,
    'surcharge': surcharge,
    'description': description,
  };
}

class ZipperLayoutOption {
  const ZipperLayoutOption({
    required this.name,
    required this.label,
    required this.surcharge,
    required this.description,
  });

  final String name;
  final String label;
  final int surcharge;
  final String description;

  Map<String, dynamic> toJson() => {
    'name': name,
    'label': label,
    'surcharge': surcharge,
    'description': description,
  };
}

class PocketOption {
  const PocketOption({
    required this.name,
    required this.surcharge,
    this.slot,
    this.description = '',
  });

  final String name;
  final int surcharge;
  final AttachSlot? slot;
  final String description;

  bool get isNone => slot == null;

  Map<String, dynamic> toJson() => {
    'name': name,
    'slot': slot?.name,
    'slotLabel': slot?.label,
    'surcharge': surcharge,
    'description': description,
  };
}

class AccessoryOption {
  const AccessoryOption({
    required this.id,
    required this.name,
    required this.slot,
    required this.surcharge,
    this.description = '',
  });

  final String id;
  final String name;
  final AttachSlot slot;
  final int surcharge;
  final String description;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'slot': slot.name,
    'slotLabel': slot.label,
    'surcharge': surcharge,
    'description': description,
  };
}

/// Thông tin đầy đủ của một mẫu balo trong danh mục cửa hàng.
/// Dùng chung cho Cửa hàng (TV1), Trình thiết kế 3D (TV2) và Lưu danh mục SQLite (TV3).
class BackpackProduct {
  const BackpackProduct({
    required this.id,
    required this.name,
    required this.tagline,
    required this.category,
    required this.description,
    required this.liters,
    required this.basePrice,
    required this.defaultColor,
    required this.previewBgColor,
    required this.supportedColors,
    required this.supportedPockets,
    required this.supportedAccessories,
  });

  final String id;
  final String name;
  final String tagline;
  final String category;
  final String description;
  final int liters;
  final int basePrice;
  final String defaultColor;
  final Color previewBgColor;
  final List<ColorOption> supportedColors;
  final List<PocketOption> supportedPockets;
  final List<AccessoryOption> supportedAccessories;

  ColorOption colorByName(String name) => supportedColors.firstWhere(
    (c) => c.name == name,
    orElse: () => supportedColors.first,
  );

  PocketOption pocketByName(String name) => supportedPockets.firstWhere(
    (p) => p.name == name,
    orElse: () => supportedPockets.first,
  );

  List<PocketOption> get supportedLeftPockets => switch (id) {
    'Mini' => const [],
    'Laptop' || schoolModel => laptopLeftPockets,
    _ => defaultLeftPockets,
  };

  PocketOption leftPocketByName(String name) => supportedLeftPockets.firstWhere(
    (p) => p.name == name,
    orElse: () => defaultLeftPockets.first,
  );

  AccessoryOption? accessoryById(String id) {
    for (final item in supportedAccessories) {
      if (item.id == id) return item;
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'tagline': tagline,
    'category': category,
    'description': description,
    'liters': liters,
    'basePrice': basePrice,
    'defaultColor': defaultColor,
    'supportedColors': supportedColors.map((c) => c.toJson()).toList(),
    'supportedPockets': supportedPockets.map((p) => p.toJson()).toList(),
    'supportedLeftPockets': supportedLeftPockets
        .map((p) => p.toJson())
        .toList(),
    'supportedAccessories': supportedAccessories
        .map((a) => a.toJson())
        .toList(),
  };
}

const int monogramSurcharge = 30000;

const List<ColorOption> defaultColors = [
  ColorOption(name: 'Rêu', color: Color(0xff557359)),
  ColorOption(name: 'Navy', color: Color(0xff354d69)),
  ColorOption(name: 'Gạch', color: Color(0xffb15e48)),
  ColorOption(name: 'Cát', color: Color(0xffb49a72)),
  ColorOption(name: 'Đen', color: Color(0xff26292e)),
  ColorOption(name: 'Kem', color: Color(0xffe2dac6)),
  ColorOption(name: 'Xanh đá', color: Color(0xff5b87a3)),
  ColorOption(name: 'Tím than', color: Color(0xff4c3d5e)),
  ColorOption(name: 'Chấm bi nâu', color: Color(0xff402922), pattern: 'dots'),
  ColorOption(name: 'Caro rêu', color: Color(0xff61644a), pattern: 'forest'),
  ColorOption(name: 'Caro xanh', color: Color(0xff425875), pattern: 'denim'),
  ColorOption(name: 'Caro đỏ', color: Color(0xff913c36), pattern: 'gingham'),
  ColorOption(name: 'Rằn ri', color: Color(0xff39382b), pattern: 'camo'),
  ColorOption(name: 'Sọc đỏ kem', color: Color(0xffa94b46), pattern: 'stripes'),
];

const List<ColorOption> defaultAccentColors = [
  ColorOption(name: 'Đồng bộ', color: Color(0xff7f8c8d), surcharge: 0),
  ColorOption(name: 'Đen', color: Color(0xff23262b), surcharge: 20000),
  ColorOption(name: 'Kem', color: Color(0xffe2dac6), surcharge: 20000),
  ColorOption(name: 'Gạch', color: Color(0xffb15e48), surcharge: 20000),
  ColorOption(name: 'Navy', color: Color(0xff354d69), surcharge: 20000),
  ColorOption(name: 'Rêu', color: Color(0xff557359), surcharge: 20000),
  ColorOption(name: 'Cát', color: Color(0xffb49a72), surcharge: 20000),
];

const List<ColorOption> defaultStrapColors = [
  ColorOption(name: 'Đồng bộ', color: Color(0xff7f8c8d), surcharge: 0),
  ColorOption(name: 'Đen', color: Color(0xff22252a), surcharge: 15000),
  ColorOption(name: 'Nâu da', color: Color(0xff6e472b), surcharge: 25000),
  ColorOption(name: 'Kem', color: Color(0xffddd3bc), surcharge: 15000),
];

const defaultZipper = 'Đồng';
const _copperZipper = ColorOption(
  name: defaultZipper,
  color: Color(0xffb87342),
  surcharge: 0,
);
const List<ColorOption> defaultZippers = [
  ColorOption(name: 'Bạc', color: Color(0xffcfd6de), surcharge: 15000),
  _copperZipper,
  ColorOption(name: 'Đen', color: Color(0xff202124), surcharge: 15000),
];

const List<ZipperLayoutOption> defaultZipperLayouts = [
  ZipperLayoutOption(
    name: 'Cơ bản',
    label: 'Cơ bản (1 khóa trước)',
    surcharge: 0,
    description: '1 khóa kéo ngang ở ngăn phụ mặt trước và khóa đỉnh chính.',
  ),
  ZipperLayoutOption(
    name: 'Hai tầng',
    label: 'Hai tầng (2 khóa ngang)',
    surcharge: 35000,
    description:
        'Thêm 1 khóa kéo ngang tầng trên mặt trước để chia ngăn gọn hơn.',
  ),
  ZipperLayoutOption(
    name: 'Dọc nhanh',
    label: 'Khóa dọc mặt trước',
    surcharge: 25000,
    description:
        'Khóa kéo dọc một bên mặt trước giúp lấy đồ nhanh bằng một tay.',
  ),
  ZipperLayoutOption(
    name: 'Đa ngăn',
    label: 'Đa ngăn (3 khóa kéo)',
    surcharge: 65000,
    description: 'Kết hợp khóa ngang, khóa tầng trên và khóa dọc cho người cần nhiều ngăn kéo.',
  ),
];

const List<MaterialOption> defaultMaterials = [
  MaterialOption(
    name: 'Canvas',
    surcharge: 0,
    specular: 0.0,
    description: 'Vải bố lì bền bỉ, nhẹ và dễ phối màu hằng ngày.',
  ),
  MaterialOption(
    name: 'Nhung tăm',
    surcharge: 0,
    specular: .025,
    description: 'Vải mềm có gân dọc nhỏ, dùng được với màu trơn và họa tiết.',
  ),
  MaterialOption(
    name: 'Da lộn',
    surcharge: 0,
    specular: .01,
    description:
        'Bề mặt lì, mềm mịn với lớp lông ngắn, có thể phối màu và họa tiết.',
  ),
  MaterialOption(
    name: 'Chống nước',
    surcharge: 50000,
    specular: 0.28,
    description: 'Vải dù phủ trượt nước, bề mặt mịn bóng nhẹ.',
  ),
  MaterialOption(
    name: 'Da PU',
    surcharge: 90000,
    specular: 0.52,
    description: 'Bề mặt giả da mịn cao cấp, đứng phom và dễ lau sạch.',
  ),
];

const List<SizeOption> defaultSizes = [
  SizeOption(
    name: 'S',
    label: 'S · Nhỏ',
    scale: 0.88,
    literDelta: -3,
    surcharge: -30000,
    description: 'Gọn nhẹ hơn, phù hợp đi học ngắn buổi.',
  ),
  SizeOption(
    name: 'M',
    label: 'M · Tiêu chuẩn',
    scale: 1.0,
    literDelta: 0,
    surcharge: 0,
    description: 'Kích thước chuẩn theo phom thiết kế gốc.',
  ),
  SizeOption(
    name: 'L',
    label: 'L · Lớn',
    scale: 1.13,
    literDelta: 5,
    surcharge: 60000,
    description: 'Tăng thêm 5 lít sức chứa cho nhiều đồ hoặc du lịch.',
  ),
];

const _sidePocketPrice = 40000;

const miniSidePocket = PocketOption(
  name: 'Túi hông',
  slot: AttachSlot.rightSide,
  surcharge: _sidePocketPrice,
);

const List<PocketOption> defaultPockets = [
  PocketOption(
    name: 'Không gắn',
    surcharge: 0,
    description: 'Giữ thân balo gọn nhẹ, không gắn túi hông phải.',
  ),
  PocketOption(
    name: 'Túi bình nước',
    slot: AttachSlot.rightSide,
    surcharge: _sidePocketPrice,
    description: 'Gắn ở hông phải, vừa bình nước 500–750 ml.',
  ),
  PocketOption(
    name: 'Túi khóa kéo',
    slot: AttachSlot.rightSide,
    surcharge: 60000,
    description: 'Gắn ở hông phải, đựng sạc, thẻ và đồ nhỏ có khóa kéo.',
  ),
];

const List<PocketOption> defaultLeftPockets = [
  PocketOption(
    name: 'Không gắn',
    surcharge: 0,
    description: 'Không gắn phụ kiện ở hông trái.',
  ),
  PocketOption(
    name: 'Túi lưới',
    slot: AttachSlot.leftSide,
    surcharge: 35000,
    description: 'Túi lưới thoáng ở hông trái để dù gấp hoặc chai nước.',
  ),
  PocketOption(
    name: 'Cổng sạc USB',
    slot: AttachSlot.leftSide,
    surcharge: 75000,
    description:
        'Cổng sạc USB ngoài gắn ở hông trái nối pin dự phòng bên trong.',
  ),
];

const List<PocketOption> laptopLeftPockets = [
  ...defaultLeftPockets,
  PocketOption(
    name: 'Túi khóa kéo',
    slot: AttachSlot.leftSide,
    surcharge: 60000,
    description: 'Túi có khóa kéo ở hông trái để đựng sạc và đồ nhỏ.',
  ),
];

const List<ColorOption> defaultMonogramColors = [
  ColorOption(name: 'Nâu đậm', color: Color(0xff2f2419)),
  ColorOption(name: 'Trắng', color: Color(0xfffafafa)),
  ColorOption(name: 'Vàng kim', color: Color(0xffd4af37)),
  ColorOption(name: 'Đỏ đô', color: Color(0xff8e2424)),
];

class StickerOption {
  const StickerOption({
    required this.name,
    required this.symbol,
    required this.surcharge,
  });

  final String name;
  final String symbol;
  String get asset => 'assets/laptop/$symbol.png';
  final int surcharge;
}

const List<StickerOption> defaultStickers = [
  StickerOption(name: 'Không gắn', symbol: '', surcharge: 0),
  StickerOption(name: 'Mèo cà chua', symbol: 'sticker0', surcharge: 20000),
  StickerOption(name: 'Ngôi sao', symbol: 'sticker1', surcharge: 20000),
  StickerOption(name: 'Mặt cười', symbol: 'sticker2', surcharge: 20000),
  StickerOption(name: 'Cầu vồng', symbol: 'sticker3', surcharge: 20000),
  StickerOption(name: 'Lucky', symbol: 'sticker4', surcharge: 20000),
];

const _charm = AccessoryOption(
  id: 'charm',
  name: 'Móc khóa',
  slot: AttachSlot.frontLower,
  surcharge: 25000,
  description: 'Móc trang trí gắn ở mặt trước túi phụ.',
);

const _sharedAccessories = [
  AccessoryOption(
    id: 'reflective',
    name: 'Dải phản quang',
    slot: AttachSlot.frontLower,
    surcharge: 30000,
    description: 'Dải phản quang an toàn khi đi buổi tối.',
  ),
  AccessoryOption(
    id: 'chestStrap',
    name: 'Đai ngực',
    slot: AttachSlot.backPanel,
    surcharge: 35000,
    description: 'Đai khóa nối hai quai đeo giúp giảm tải vai.',
  ),
  AccessoryOption(
    id: 'backZip',
    name: 'Khóa ẩn chống trộm',
    slot: AttachSlot.backPanel,
    surcharge: 35000,
    description: 'Ngăn khóa kéo ẩn ở mặt lưng đựng ví, hộ chiếu an toàn.',
  ),
];

const List<AccessoryOption> defaultAccessories = [
  _charm,
  AccessoryOption(
    id: 'waterBottle',
    name: 'Bình nước',
    slot: AttachSlot.rightSide,
    surcharge: 45000,
    description: 'Bình nước gắn vào túi bình nước bên hông.',
  ),
  ..._sharedAccessories,
];

MaterialOption materialByName(String name) => defaultMaterials.firstWhere(
  (m) => m.name == name,
  orElse: () => defaultMaterials.first,
);

SizeOption sizeByName(String name) => defaultSizes.firstWhere(
  (s) => s.name == name,
  orElse: () => defaultSizes[1],
);

ColorOption accentColorByName(String name) => defaultAccentColors.firstWhere(
  (c) => c.name == name,
  orElse: () => defaultAccentColors.first,
);

ColorOption strapColorByName(String name) => defaultStrapColors.firstWhere(
  (c) => c.name == name,
  orElse: () => defaultStrapColors.first,
);

ColorOption zipperByName(String name) {
  final current = switch (name) {
    'Vàng đồng' => defaultZipper,
    'Đen mờ' => 'Đen',
    _ => name,
  };
  return defaultZippers.firstWhere(
    (z) => z.name == current,
    orElse: () => _copperZipper,
  );
}

ZipperLayoutOption zipperLayoutByName(String name) =>
    defaultZipperLayouts.firstWhere(
      (z) => z.name == name,
      orElse: () => defaultZipperLayouts.first,
    );

ColorOption monogramColorByName(String name) =>
    defaultMonogramColors.firstWhere(
      (c) => c.name == name,
      orElse: () => defaultMonogramColors.first,
    );

StickerOption stickerByName(String name) => defaultStickers.firstWhere(
  (s) => s.name == name,
  orElse: () => defaultStickers.first,
);

/// Danh mục sản phẩm chuẩn của cửa hàng.
const schoolModel = 'Balo học đường';

String canonicalModel(String id) => switch (id) {
  'Campus' => 'Urban Patchwork',
  'Metro' => 'Cầu lông',
  'Trail' => 'Sunbeam Adventure',
  'Mint Green' || 'Pale Trail' => schoolModel,
  _ => id,
};

const schoolColors = [
  ColorOption(name: 'Bạc hà', color: Color(0xff81c6aa)),
  ...defaultColors,
];
const List<BackpackProduct> catalogProducts = [
  BackpackProduct(
    id: 'Urban Patchwork',
    category: 'Đi học',
    name: 'Urban Patchwork',
    tagline: 'Balo đi học dáng bo tròn',
    description: 'Dáng bo tròn năng động, có ngăn trước rộng, dễ quan sát khi phối màu thân.',
    liters: 18,
    basePrice: 390000,
    defaultColor: 'Rêu',
    previewBgColor: Color(0xffe4e8db),
    supportedColors: defaultColors,
    supportedPockets: defaultPockets,
    supportedAccessories: defaultAccessories,
  ),
  BackpackProduct(
    id: 'Laptop',
    category: 'Công sở',
    name: 'Laptop',
    tagline: 'Balo laptop dáng đứng chữ nhật',
    description: 'Thân cao vuông vức, ngăn chứa rộng rãi cho laptop và tài liệu, gắn túi hông gọn gàng.',
    liters: 24,
    basePrice: 490000,
    defaultColor: 'Navy',
    previewBgColor: Color(0xffdfe5ec),
    supportedColors: defaultColors,
    supportedPockets: defaultPockets,
    supportedAccessories: defaultAccessories,
  ),
  BackpackProduct(
    id: 'Thể thao',
    name: 'Thể thao',
    category: 'Thể thao',
    tagline: 'Balo thể thao dáng gọn',
    description: 'Thân bo tròn, quai ôm vai và ngăn trước rộng để đựng đồ tập.',
    liters: 20,
    basePrice: 450000,
    defaultColor: 'Kem',
    previewBgColor: Color(0xffe4ede9),
    supportedColors: defaultColors,
    supportedPockets: defaultPockets,
    supportedAccessories: defaultAccessories,
  ),
  BackpackProduct(
    id: 'Mini',
    name: 'Balo Mini',
    category: 'Đi học',
    tagline: 'Balo mini dáng vòm',
    description: 'Thân gọn cho buổi học ngắn và những chuyến đi quanh phố.',
    liters: 12,
    basePrice: 310000,
    defaultColor: 'Kem',
    previewBgColor: Color(0xffede3d6),
    supportedColors: defaultColors,
    supportedPockets: [
      PocketOption(name: 'Không gắn', surcharge: 0),
      miniSidePocket,
    ],
    supportedAccessories: [_charm, ..._sharedAccessories],
  ),
  BackpackProduct(
    id: 'Cầu lông',
    name: 'Cầu lông',
    category: 'Thể thao',
    tagline: 'Balo cầu lông',
    description: 'Dáng thể thao với ngăn trước tiện để phụ kiện cầu lông.',
    liters: 20,
    basePrice: 540000,
    defaultColor: 'Cát',
    previewBgColor: Color(0xffefe3ce),
    supportedColors: defaultColors,
    supportedPockets: defaultPockets,
    supportedAccessories: defaultAccessories,
  ),
  BackpackProduct(
    id: 'Sunbeam Adventure',
    name: 'Sunbeam Adventure',
    category: 'Dã ngoại',
    tagline: 'Balo đường dài',
    description: 'Thân rộng và quai đeo bản lớn cho chuyến dã ngoại.',
    liters: 30,
    basePrice: 690000,
    defaultColor: 'Rêu',
    previewBgColor: Color(0xffdce5d2),
    supportedColors: defaultColors,
    supportedPockets: defaultPockets,
    supportedAccessories: defaultAccessories,
  ),
  BackpackProduct(
    id: 'Rolltop',
    name: 'Rolltop',
    category: 'Dã ngoại',
    tagline: 'Balo miệng cuộn',
    description: 'Miệng cuộn ngang và đai giữa cho chuyến đi cuối tuần.',
    liters: 26,
    basePrice: 620000,
    defaultColor: 'Gạch',
    previewBgColor: Color(0xfff2dfd0),
    supportedColors: defaultColors,
    supportedPockets: defaultPockets,
    supportedAccessories: defaultAccessories,
  ),
  BackpackProduct(
    id: 'Rolltop Wide',
    name: 'Rolltop Wide',
    category: 'Đi học',
    tagline: 'Balo miệng cuộn bản rộng',
    description: 'Phom rộng và miệng cuộn linh hoạt cho sách vở và đồ cá nhân.',
    liters: 26,
    basePrice: 620000,
    defaultColor: 'Gạch',
    previewBgColor: Color(0xfff2dfd0),
    supportedColors: defaultColors,
    supportedPockets: defaultPockets,
    supportedAccessories: defaultAccessories,
  ),
  BackpackProduct(
    id: schoolModel,
    name: schoolModel,
    category: 'Đi học',
    tagline: 'Balo đi học · 3D',
    description: 'Dáng bo tròn với túi trước nổi và quai đeo cong.',
    liters: 20,
    basePrice: 420000,
    defaultColor: 'Bạc hà',
    previewBgColor: Color(0xffdcf0e6),
    supportedColors: schoolColors,
    supportedPockets: defaultPockets,
    supportedAccessories: defaultAccessories,
  ),
];

BackpackProduct productById(String modelId) => catalogProducts.firstWhere(
  (p) => p.id == canonicalModel(modelId),
  orElse: () => catalogProducts.first,
);

/// 5 dáng model 3D chuẩn dành cho màn Tự thiết kế.
const List<String> studioModelIds = [
  'Urban Patchwork',
  'Laptop',
  'Thể thao',
  'Mini',
  'Rolltop',
];

List<BackpackProduct> get studioModels => [
  for (final id in studioModelIds) productById(id),
];
