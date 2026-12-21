import 'package:material_ui/material_ui.dart';

/// Vị trí gắn túi hoặc phụ kiện trên balo.
/// Dùng chung cho Thành viên 1 (dữ liệu & tính giá) và Thành viên 2 (kiểm tra xung đột 3D).
enum AttachSlot {
  rightSide('Hông phải'),
  frontLower('Mặt trước');

  const AttachSlot(this.label);
  final String label;
}

class ColorOption {
  const ColorOption({
    required this.name,
    required this.color,
    this.surcharge = 0,
  });

  final String name;
  final Color color;
  final int surcharge;

  Map<String, dynamic> toJson() => {
    'name': name,
    'hex': color.toARGB32(),
    'surcharge': surcharge,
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
    'supportedAccessories': supportedAccessories
        .map((a) => a.toJson())
        .toList(),
  };
}

const List<ColorOption> defaultColors = [
  ColorOption(name: 'Rêu', color: Color(0xff557359)),
  ColorOption(name: 'Navy', color: Color(0xff354d69)),
  ColorOption(name: 'Gạch', color: Color(0xffb15e48)),
  ColorOption(name: 'Cát', color: Color(0xffb49a72)),
];

const List<PocketOption> defaultPockets = [
  PocketOption(
    name: 'Không gắn',
    surcharge: 0,
    description: 'Giữ thân balo gọn nhẹ, không gắn túi hông.',
  ),
  PocketOption(
    name: 'Túi bình nước',
    slot: AttachSlot.rightSide,
    surcharge: 40000,
    description: 'Gắn ở hông phải, vừa bình nước 500–750 ml.',
  ),
  PocketOption(
    name: 'Túi khóa kéo',
    slot: AttachSlot.rightSide,
    surcharge: 60000,
    description: 'Gắn ở hông phải, đựng sạc, thẻ và đồ nhỏ có khóa kéo.',
  ),
];

const List<AccessoryOption> defaultAccessories = [
  AccessoryOption(
    id: 'charm',
    name: 'Móc khóa',
    slot: AttachSlot.frontLower,
    surcharge: 25000,
    description: 'Móc trang trí gắn ở mặt trước túi phụ.',
  ),
];

/// Danh mục sản phẩm chuẩn của cửa hàng.
const List<BackpackProduct> catalogProducts = [
  BackpackProduct(
    id: 'Campus',
    category: 'Đi học',
    name: 'Campus',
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
    id: 'Mini',
    name: 'Mini',
    category: 'Đi học',
    tagline: 'Balo mini dáng thấp',
    description: 'Thân gọn cho buổi học ngắn và những chuyến đi quanh phố.',
    liters: 12,
    basePrice: 310000,
    defaultColor: 'Gạch',
    previewBgColor: Color(0xfff4ddd5),
    supportedColors: defaultColors,
    supportedPockets: defaultPockets,
    supportedAccessories: defaultAccessories,
  ),
  BackpackProduct(
    id: 'Metro',
    name: 'Metro',
    category: 'Công sở',
    tagline: 'Balo nắp gập hai khóa',
    description: 'Nắp phủ rộng và hai đai dọc tạo phom cặp tài liệu.',
    liters: 20,
    basePrice: 540000,
    defaultColor: 'Cát',
    previewBgColor: Color(0xffefe3ce),
    supportedColors: defaultColors,
    supportedPockets: defaultPockets,
    supportedAccessories: defaultAccessories,
  ),
  BackpackProduct(
    id: 'Trail',
    name: 'Trail',
    category: 'Dã ngoại',
    tagline: 'Balo đường dài',
    description: 'Thân cao với hai đai ngang ôm sát ngăn chính.',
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
];

BackpackProduct productById(String modelId) => catalogProducts.firstWhere(
  (p) => p.id == modelId,
  orElse: () => catalogProducts.first,
);
