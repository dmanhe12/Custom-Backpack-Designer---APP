import 'package:custom_backpack_designer/design.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('School models share a catalog entry and Laptop pocket options', () {
    final school = productById(schoolModel);
    final laptop = productById('Laptop');
    for (final old in ['Mint Green', 'Pale Trail']) {
      final d = Design.fromJson({
        'model': old,
        'leftPocket': 'Túi khóa kéo',
        'pocket': 'Túi khóa kéo',
        'material': 'Da lộn',
        'swapSides': true,
      });
      expect(d.model, schoolModel);
      expect(d.product, same(school));
      expect(d.color, old == 'Pale Trail' ? 'Cát' : 'Bạc hà');
      expect(d.total, school.basePrice + 120000);
      expect(d.copy().sameConfig(d), isTrue);
      expect(d.toJson()['model'], schoolModel);
    }
    expect(school.supportedPockets, laptop.supportedPockets);
    expect(school.supportedLeftPockets, laptop.supportedLeftPockets);
  });
  group('Danh mục sản phẩm (Catalog Data)', () {
    test('Có đủ hai mẫu Campus và Laptop với thông tin giá gốc, dung tích, vị trí gắn', () {
      expect(catalogProducts.map((p) => p.id).toSet(), {
        'Urban Patchwork',
        'Laptop',
        'Thể thao',
        'Mini',
        'Cầu lông',
        'Sunbeam Adventure',
        'Rolltop Wide',
        'Rolltop',
        schoolModel,
      });

      final campus = productById('Campus');
      expect(campus.liters, 18);
      expect(campus.basePrice, 390000);
      expect(
        campus.supportedColors.where((c) => c.pattern == null),
        hasLength(8),
      );
      expect(
        campus.supportedColors.where((c) => c.pattern != null),
        hasLength(6),
      );
      expect(campus.pocketByName('Túi bình nước').slot, AttachSlot.rightSide);
      expect(campus.pocketByName('Túi khóa kéo').slot, AttachSlot.rightSide);
      expect(campus.accessoryById('charm')?.slot, AttachSlot.frontLower);

      final laptop = productById('Laptop');
      expect(laptop.liters, 24);
      expect(laptop.basePrice, 490000);
      expect(laptop.toJson()['basePrice'], 490000);
    });
  });

  group('Hàm tính giá dùng chung (calculatePrice)', () {
    test('Tính đúng giá gốc khi chưa chọn túi và phụ kiện', () {
      final campus = Design('Campus');
      final campusPrice = calculatePrice(campus);
      expect(campusPrice.basePrice, 390000);
      expect(campusPrice.surcharges, isEmpty);
      expect(campusPrice.totalPrice, 390000);

      final laptop = Design('Laptop');
      final laptopPrice = calculatePrice(laptop);
      expect(laptopPrice.basePrice, 490000);
      expect(laptopPrice.totalPrice, 490000);
    });

    test('Thao tác THÊM túi và phụ kiện cộng đúng từng khoản phụ thu', () {
      final design = Design('Campus')
        ..pocket = 'Túi bình nước'
        ..charm = true;

      final price = calculatePrice(design);
      expect(price.basePrice, 390000);
      expect(price.surcharges.length, 2);
      expect(price.surchargeTotal, 65000);
      expect(price.totalPrice, 455000);
      expect(price.asMap, {
        'Giá gốc': 390000,
        'Túi bình nước': 40000,
        'Móc khóa': 25000,
      });
    });

    test('Thao tác BỎ túi và phụ kiện trừ đúng khoản phụ thu tương ứng', () {
      final design = Design('Campus', pocket: 'Túi khóa kéo', charm: true);
      expect(calculatePrice(design).totalPrice, 475000);

      // Bỏ túi hông
      design.pocket = 'Không gắn';
      final afterRemovePocket = calculatePrice(design);
      expect(afterRemovePocket.asMap.containsKey('Túi khóa kéo'), isFalse);
      expect(afterRemovePocket.totalPrice, 415000);

      // Bỏ móc khóa
      design.charm = false;
      final afterRemoveCharm = calculatePrice(design);
      expect(afterRemoveCharm.surcharges, isEmpty);
      expect(afterRemoveCharm.totalPrice, 390000);
    });

    test('Thao tác THAY TÚI loại bỏ hoàn toàn phí của túi cũ', () {
      final design = Design('Campus', pocket: 'Túi bình nước');
      expect(calculatePrice(design).totalPrice, 430000);

      // Thay từ Túi bình nước (+40.000đ) sang Túi khóa kéo (+60.000đ)
      design.pocket = 'Túi khóa kéo';
      final replaced = calculatePrice(design);
      expect(replaced.asMap.containsKey('Túi bình nước'), isFalse);
      expect(replaced.asMap['Túi khóa kéo'], 60000);
      expect(replaced.totalPrice, 450000);

      // Thay ngược lại từ Túi khóa kéo sang Túi bình nước
      design.pocket = 'Túi bình nước';
      final reverted = calculatePrice(design);
      expect(reverted.asMap.containsKey('Túi khóa kéo'), isFalse);
      expect(reverted.asMap['Túi bình nước'], 40000);
      expect(reverted.totalPrice, 430000);
    });

    test('So sánh chênh lệch giá giữa hai thiết kế hợp lệ (comparePrices)', () {
      final designA = Design(
        'Campus',
        name: 'Đi học cơ bản',
        color: 'Rêu',
        pocket: 'Túi bình nước',
        charm: false,
      );
      final designB = Design(
        'Campus',
        name: 'Đi học nâng cấp',
        color: 'Navy',
        pocket: 'Túi khóa kéo',
        charm: true,
      );

      final cmp = comparePrices(designA, designB);
      expect(cmp.breakdownA.totalPrice, 430000);
      expect(cmp.breakdownB.totalPrice, 475000);
      expect(cmp.absoluteDiff, 45000);
      expect(
        cmp.diffs.map((d) => d.label),
        containsAll(['Túi bình nước', 'Túi khóa kéo', 'Móc khóa']),
      );
    });

    test(
      'Tính đúng phụ thu phối màu từng phần, chất liệu, hông trái và thêu tên',
      () {
        final design = Design(
          'Campus',
          color: 'Đen',
          accentColor: 'Kem', // +20k
          strapColor: 'Nâu da', // +25k
          zipper: 'Bạc', // +15k
          material: 'Da PU', // +90k
          leftPocket: 'Cổng sạc USB', // +75k
          reflective: true, // +30k
          chestStrap: true, // +35k
          monogram: 'manh', // +30k
        );

        final price = calculatePrice(design);
        // 390k + 20k + 25k + 15k + 90k + 75k + 30k + 35k + 30k = 710k
        expect(price.totalPrice, 710000);
        expect(price.asMap['Thêu tên "MANH"'], 30000);
        expect(price.asMap['Chất liệu Da PU'], 90000);
        expect(price.asMap['Cổng sạc USB'], 75000);
      },
    );

    test('Thay đổi kích thước S / M / L cập nhật đúng dung tích và giá', () {
      final small = Design('Campus', size: 'S');
      expect(small.liters, 15);
      expect(calculatePrice(small).totalPrice, 360000);

      final medium = Design('Campus', size: 'M');
      expect(medium.liters, 18);
      expect(calculatePrice(medium).totalPrice, 390000);

      final large = Design('Campus', size: 'L');
      expect(large.liters, 23);
      expect(calculatePrice(large).totalPrice, 450000);
    });

    test('Chỉnh tỉ lệ kích thước mượt và thêm nhiều vị trí khóa kéo', () {
      final custom = Design(
        'Campus',
        size: 'Tùy chỉnh',
        sizeScale: 1.10,
        zipperLayout: 'Đa ngăn',
        backZip: true,
      );
      expect(custom.liters, 20);
      // 390k + 30k (size +10%) + 65k (Đa ngăn) + 35k (Khóa ẩn lưng) = 520k
      expect(calculatePrice(custom).totalPrice, 520000);
    });
  });
}
