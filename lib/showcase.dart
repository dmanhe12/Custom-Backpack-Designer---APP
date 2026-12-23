import 'design.dart';

// The first swatch is the display color. Use catalog names so the editor,
// 3D viewer, cart and pricing engine all receive the same configuration.
const _swatches = <String, List<String>>{
  'Urban Patchwork': ['Rêu', 'Cát', 'Navy', 'Gạch'],
  'Laptop': ['Navy', 'Đen', 'Cát', 'Rêu'],
  'Thể thao': ['Xanh đá', 'Navy', 'Kem', 'Đen'],
  'Mini': ['Kem', 'Gạch', 'Rêu', 'Cát'],
  'Cầu lông': ['Cát', 'Rêu', 'Navy', 'Đen'],
  'Sunbeam Adventure': ['Gạch', 'Rêu', 'Cát', 'Navy'],
  'Rolltop': ['Gạch', 'Cát', 'Rêu', 'Navy'],
  'Rolltop Wide': ['Tím than', 'Đen', 'Navy', 'Rêu'],
  schoolModel: ['Bạc hà', 'Kem', 'Gạch', 'Navy'],
};

List<String> showcaseColors(BackpackProduct p) => [
  ...{...?_swatches[p.id], p.defaultColor, 'Navy', 'Rêu', 'Cát', 'Gạch'},
];

Design showcaseDesign(BackpackProduct p, [String? selected]) {
  final finish = switch (p.id) {
    'Laptop' => 'Da PU',
    'Rolltop' || 'Cầu lông' => 'Da lộn',
    'Mini' || schoolModel => 'Nhung tăm',
    'Thể thao' || 'Sunbeam Adventure' => 'Chống nước',
    _ => 'Canvas',
  };
  final body = selected ?? showcaseColors(p).first;
  final (front, straps, zip, lining) = switch ((p.id, body)) {
    ('Laptop', 'Navy') => ('Đen', 'Đen', 'Bạc', 'Xanh đá'),
    ('Urban Patchwork', 'Rêu') => ('Cát', 'Nâu da', 'Đồng', 'Kem'),
    ('Mini', 'Kem') => ('Cát', 'Nâu da', 'Đồng', 'Kem'),
    ('Sunbeam Adventure', 'Gạch') => ('Đen', 'Kem', 'Đen', 'Cát'),
    ('Cầu lông', 'Cát') => ('Rêu', 'Đen', 'Đen', 'Rêu'),
    (_, 'Navy') => ('Cát', 'Nâu da', 'Đồng', 'Cát'),
    ('Sunbeam Adventure', 'Rêu') ||
    ('Urban Patchwork', 'Cát') => ('Kem', 'Đen', 'Đồng', 'Cát'),
    (_, 'Rêu') => ('Đen', 'Đen', 'Đồng', 'Cát'),
    (_, 'Cát') => ('Kem', 'Nâu da', 'Đồng', 'Kem'),
    (_, 'Gạch') => ('Cát', 'Nâu da', 'Đồng', 'Kem'),
    (_, 'Kem') => ('Rêu', 'Nâu da', 'Đồng', 'Rêu'),
    (_, 'Xanh đá') => ('Navy', 'Đen', 'Bạc', 'Navy'),
    (_, 'Đen') => ('Navy', 'Nâu da', 'Bạc', 'Xanh đá'),
    (_, 'Tím than') => ('Đen', 'Kem', 'Bạc', 'Tím than'),
    (_, 'Bạc hà') => ('Kem', 'Kem', 'Bạc', 'Kem'),
    _ => ('Đồng bộ', 'Đồng bộ', defaultZipper, 'Kem'),
  };
  return Design(
    p.id,
    color: body,
    material: finish,
    accentColor: front,
    strapColor: straps,
    zipper: zip,
    lining: lining,
  );
}

/// Một sản phẩm balo phối sẵn bày bán trong tab Cửa hàng (30 mẫu).
class StoreListing {
  const StoreListing({
    required this.id,
    required this.name,
    required this.modelId,
    required this.category,
    required this.tagline,
    required this.description,
    required this.defaultColor,
    required this.material,
    this.accentColor = 'Đồng bộ',
    this.strapColor = 'Đồng bộ',
    this.zipper = defaultZipper,
    this.zipperLayout = 'Cơ bản',
    this.pocket = 'Không gắn',
    this.leftPocket = 'Không gắn',
    this.charm = false,
    this.waterBottle = false,
    this.rainCover = false,
    this.reflective = false,
    this.chestStrap = false,
    this.backZip = false,
    this.sticker = 'Không gắn',
    this.isBaseShowcase = false,
  });

  final String id;
  final String name;
  final String modelId;
  final String category;
  final String tagline;
  final String description;
  final String defaultColor;
  final String material;
  final String accentColor;
  final String strapColor;
  final String zipper;
  final String zipperLayout;
  final String pocket;
  final String leftPocket;
  final bool charm;
  final bool waterBottle;
  final bool rainCover;
  final bool reflective;
  final bool chestStrap;
  final bool backZip;
  final String sticker;
  final bool isBaseShowcase;

  BackpackProduct get product => productById(modelId);
  int get liters => product.liters;

  List<String> get swatches => [
    ...{defaultColor, ...showcaseColors(product)},
  ];

  Design buildDesign([String? selectedColor]) {
    if (isBaseShowcase) {
      return showcaseDesign(product, selectedColor ?? defaultColor);
    }
    return Design(
      modelId,
      name: name,
      color: selectedColor ?? defaultColor,
      material: material,
      accentColor: accentColor,
      strapColor: strapColor,
      zipper: zipper,
      zipperLayout: zipperLayout,
      pocket: pocket,
      leftPocket: leftPocket,
      charm: charm,
      waterBottle: waterBottle,
      rainCover: rainCover,
      reflective: reflective,
      chestStrap: chestStrap,
      backZip: backZip,
      sticker: sticker,
    );
  }
}

/// 30 mẫu balo phối sẵn trong Cửa hàng (9 mẫu tiêu biểu + 21 phiên bản phối sẵn).
final List<StoreListing> storeListings = [
  // 9 mẫu tiêu biểu gốc (giữ nguyên id/name để tương thích 100% với bộ test & favorites)
  for (final p in catalogProducts)
    StoreListing(
      id: p.id,
      name: p.name,
      modelId: p.id,
      category: p.category,
      tagline: p.tagline,
      description: p.description,
      defaultColor: showcaseColors(p).first,
      material: showcaseDesign(p).material,
      isBaseShowcase: true,
    ),

  // 21 phiên bản phối sẵn mở rộng cho đủ 30 mẫu trong Cửa hàng
  // --- Đi học (+6 mẫu -> tổng 10 Đi học) ---
  const StoreListing(
    id: 'urban-caro-xanh',
    name: 'Urban Caro Xanh',
    modelId: 'Urban Patchwork',
    category: 'Đi học',
    tagline: 'Balo đi học họa tiết denim',
    description: 'Phối họa tiết caro xanh trẻ trung kèm túi bình nước hông phải.',
    defaultColor: 'Caro xanh',
    material: 'Canvas',
    accentColor: 'Navy',
    pocket: 'Túi bình nước',
  ),
  const StoreListing(
    id: 'urban-den-pu',
    name: 'Urban Đen Tối Giản',
    modelId: 'Urban Patchwork',
    category: 'Đi học',
    tagline: 'Balo đi học da PU khóa bạc',
    description: 'Tông đen thanh lịch dễ phối đồ, chất liệu da PU chống thấm nhẹ.',
    defaultColor: 'Đen',
    material: 'Da PU',
    accentColor: 'Đen',
    zipper: 'Bạc',
  ),
  const StoreListing(
    id: 'urban-soc-do',
    name: 'Urban Sọc Đỏ Kem',
    modelId: 'Urban Patchwork',
    category: 'Đi học',
    tagline: 'Balo sọc đỏ vintage kèm móc khóa',
    description: 'Nổi bật với họa tiết sọc đỏ kem, ngăn phụ kem và móc khóa xinh.',
    defaultColor: 'Sọc đỏ kem',
    material: 'Canvas',
    accentColor: 'Kem',
    charm: true,
  ),
  const StoreListing(
    id: 'mini-cham-bi',
    name: 'Mini Chấm Bi Nâu',
    modelId: 'Mini',
    category: 'Đi học',
    tagline: 'Balo mini nhung tăm vintage',
    description: 'Họa tiết chấm bi nâu trên nền nhung tăm mềm mại, kèm móc khóa.',
    defaultColor: 'Chấm bi nâu',
    material: 'Nhung tăm',
    accentColor: 'Kem',
    charm: true,
  ),
  const StoreListing(
    id: 'mini-gach-suede',
    name: 'Mini Gạch Cổ Điển',
    modelId: 'Mini',
    category: 'Đi học',
    tagline: 'Balo mini da lộn tông đất',
    description: 'Nhỏ gọn đi học thêm hoặc dạo phố, chất liệu da lộn mịn kèm túi hông.',
    defaultColor: 'Gạch',
    material: 'Da lộn',
    accentColor: 'Cát',
    pocket: 'Túi hông',
  ),
  const StoreListing(
    id: 'hoc-duong-kem',
    name: 'Học Đường Kem Sữa',
    modelId: schoolModel,
    category: 'Đi học',
    tagline: 'Balo học đường sáng màu 3D',
    description: 'Tông kem nhẹ nhàng, kèm túi bình nước và sticker ngôi sao.',
    defaultColor: 'Kem',
    material: 'Canvas',
    accentColor: 'Cát',
    pocket: 'Túi bình nước',
    sticker: 'Ngôi sao',
  ),

  // --- Công sở (+6 mẫu -> tổng 7 Công sở) ---
  const StoreListing(
    id: 'laptop-executive-black',
    name: 'Laptop Đen Doanh Nhân',
    modelId: 'Laptop',
    category: 'Công sở',
    tagline: 'Da PU cao cấp · Cổng sạc USB',
    description: 'Thiết kế đứng phom cho dân văn phòng, tích hợp cổng USB và khóa ẩn.',
    defaultColor: 'Đen',
    material: 'Da PU',
    accentColor: 'Đen',
    strapColor: 'Đen',
    zipper: 'Bạc',
    leftPocket: 'Cổng sạc USB',
    backZip: true,
  ),
  const StoreListing(
    id: 'laptop-cat-suede',
    name: 'Laptop Cát Thanh Lịch',
    modelId: 'Laptop',
    category: 'Công sở',
    tagline: 'Da lộn mềm · Túi khóa kéo hông',
    description: 'Tông màu cát trang nhã, gắn thêm túi khóa kéo đựng sạc và chuột.',
    defaultColor: 'Cát',
    material: 'Da lộn',
    accentColor: 'Kem',
    strapColor: 'Nâu da',
    pocket: 'Túi khóa kéo',
  ),
  const StoreListing(
    id: 'laptop-reu-waterproof',
    name: 'Laptop Rêu Chống Nước',
    modelId: 'Laptop',
    category: 'Công sở',
    tagline: 'Vải dù trượt nước · Cổng USB',
    description: 'Bảo vệ laptop an toàn dưới mưa nhẹ, có cổng sạc USB tiện dụng.',
    defaultColor: 'Rêu',
    material: 'Chống nước',
    accentColor: 'Đen',
    leftPocket: 'Cổng sạc USB',
  ),
  const StoreListing(
    id: 'laptop-xanh-da-pro',
    name: 'Laptop Xanh Đá Hai Tầng',
    modelId: 'Laptop',
    category: 'Công sở',
    tagline: 'Da PU xanh đá · 2 ngăn khóa trước',
    description: 'Phân chia tài liệu gọn gàng với khóa kéo hai tầng mặt trước.',
    defaultColor: 'Xanh đá',
    material: 'Da PU',
    accentColor: 'Navy',
    zipper: 'Bạc',
    zipperLayout: 'Hai tầng',
  ),
  const StoreListing(
    id: 'urban-office-navy',
    name: 'Urban Công Sở Navy',
    modelId: 'Urban Patchwork',
    category: 'Công sở',
    tagline: 'Dáng gọn đi làm · Túi khóa kéo',
    description: 'Phiên bản công sở tối giản màu Navy da PU kèm túi phụ kiện hông.',
    defaultColor: 'Navy',
    material: 'Da PU',
    accentColor: 'Đen',
    pocket: 'Túi khóa kéo',
  ),
  const StoreListing(
    id: 'rolltop-office-black',
    name: 'Rolltop Công Sở Đen',
    modelId: 'Rolltop Wide',
    category: 'Công sở',
    tagline: 'Miệng cuộn chống nước · Cổng USB',
    description: 'Không gian 26L rộng rãi cho laptop 16 inch, vải dù chống nước.',
    defaultColor: 'Đen',
    material: 'Chống nước',
    accentColor: 'Đen',
    leftPocket: 'Cổng sạc USB',
  ),

  // --- Thể thao (+4 mẫu -> tổng 6 Thể thao) ---
  const StoreListing(
    id: 'sport-den-reflect',
    name: 'Thể Thao Đen Phản Quang',
    modelId: 'Thể thao',
    category: 'Thể thao',
    tagline: 'Chống nước · An toàn chạy tối',
    description: 'Tích hợp dải phản quang mặt trước và túi bình nước bên hông.',
    defaultColor: 'Đen',
    material: 'Chống nước',
    accentColor: 'Đen',
    pocket: 'Túi bình nước',
    reflective: true,
  ),
  const StoreListing(
    id: 'sport-navy-active',
    name: 'Thể Thao Navy Năng Động',
    modelId: 'Thể thao',
    category: 'Thể thao',
    tagline: 'Kèm bình nước · Đai ngực cố định',
    description: 'Đầy đủ túi bình nước, bình nước và đai ngực chắc chắn khi di chuyển.',
    defaultColor: 'Navy',
    material: 'Chống nước',
    accentColor: 'Kem',
    pocket: 'Túi bình nước',
    waterBottle: true,
    chestStrap: true,
  ),
  const StoreListing(
    id: 'badminton-reu-pro',
    name: 'Cầu Lông Rêu Pro',
    modelId: 'Cầu lông',
    category: 'Thể thao',
    tagline: 'Balo sân cầu · Phản quang & túi nước',
    description: 'Màu rêu thể thao vải chống nước, kèm túi bình nước và dải phản quang.',
    defaultColor: 'Rêu',
    material: 'Chống nước',
    accentColor: 'Đen',
    pocket: 'Túi bình nước',
    reflective: true,
  ),
  const StoreListing(
    id: 'badminton-den-pu',
    name: 'Cầu Lông Đen Carbon',
    modelId: 'Cầu lông',
    category: 'Thể thao',
    tagline: 'Da PU cứng cáp · Đai ngực trợ lực',
    description: 'Phom khỏe khoắn tông đen da PU, gắn túi khóa kéo và đai ngực.',
    defaultColor: 'Đen',
    material: 'Da PU',
    accentColor: 'Đen',
    pocket: 'Túi khóa kéo',
    chestStrap: true,
  ),

  // --- Dã ngoại (+5 mẫu -> tổng 7 Dã ngoại) ---
  const StoreListing(
    id: 'sunbeam-camo-trail',
    name: 'Sunbeam Rằn Ri Rừng',
    modelId: 'Sunbeam Adventure',
    category: 'Dã ngoại',
    tagline: '30L đường dài · Họa tiết rằn ri',
    description: 'Chuyên trekking ngắn ngày với vải chống nước, đai ngực và túi bình nước.',
    defaultColor: 'Rằn ri',
    material: 'Chống nước',
    accentColor: 'Đen',
    pocket: 'Túi bình nước',
    chestStrap: true,
  ),
  const StoreListing(
    id: 'sunbeam-navy-rain',
    name: 'Sunbeam Navy Du Lịch',
    modelId: 'Sunbeam Adventure',
    category: 'Dã ngoại',
    tagline: '30L chống nước · Cổng sạc USB',
    description: 'Chất liệu vải chống nước bền bỉ kèm cổng sạc USB và đai ngực cho chuyến đi dài ngày.',
    defaultColor: 'Navy',
    material: 'Chống nước',
    accentColor: 'Cát',
    leftPocket: 'Cổng sạc USB',
    chestStrap: true,
  ),
  const StoreListing(
    id: 'rolltop-caro-reu',
    name: 'Rolltop Caro Rêu',
    modelId: 'Rolltop',
    category: 'Dã ngoại',
    tagline: 'Miệng cuộn dã ngoại · Đai ngực',
    description: 'Họa tiết caro rêu cổ điển, vải chống nước kèm túi bình nước và đai ngực.',
    defaultColor: 'Caro rêu',
    material: 'Chống nước',
    accentColor: 'Đen',
    pocket: 'Túi bình nước',
    chestStrap: true,
  ),
  const StoreListing(
    id: 'rolltop-cat-weekend',
    name: 'Rolltop Cát Cuối Tuần',
    modelId: 'Rolltop',
    category: 'Dã ngoại',
    tagline: 'Canvas nhẹ · Túi lưới & móc khóa',
    description: 'Phối màu cát sáng phong cách du lịch tối giản, có túi lưới hông trái.',
    defaultColor: 'Cát',
    material: 'Canvas',
    accentColor: 'Kem',
    leftPocket: 'Túi lưới',
    charm: true,
  ),
  const StoreListing(
    id: 'rolltop-den-outdoor',
    name: 'Rolltop Đen Chống Nước',
    modelId: 'Rolltop',
    category: 'Dã ngoại',
    tagline: 'Phản quang · Khóa ẩn chống trộm',
    description: 'An toàn cho các chuyến phượt với vải trượt nước, phản quang và khóa ẩn lưng.',
    defaultColor: 'Đen',
    material: 'Chống nước',
    accentColor: 'Đen',
    reflective: true,
    backZip: true,
  ),
];
