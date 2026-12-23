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
