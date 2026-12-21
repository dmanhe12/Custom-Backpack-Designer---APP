import 'package:custom_backpack_designer/design.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Danh mục sản phẩm (Catalog Data)', () {
    test('Có đủ hai mẫu Campus và Laptop với thông tin giá gốc, dung tích, vị trí gắn', () {
      expect(catalogProducts.map((p) => p.id).toSet(), {
        'Campus',
        'Laptop',
        'Mini',
        'Metro',
        'Trail',
        'Rolltop',
      });

      final campus = productById('Campus');
      expect(campus.liters, 18);
      expect(campus.basePrice, 390000);
      expect(campus.supportedColors.length, 4);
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
  });
}
