import 'package:custom_backpack_designer/compatibility.dart';
import 'package:custom_backpack_designer/design.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Kiểm tra tương thích vị trí gắn (Thành viên 2)', () {
    test('Không có xung đột khi gắn túi lần đầu hoặc tháo túi', () {
      final design = Design('Campus');
      expect(checkPocketConflict(design, 'Túi bình nước'), isNull);

      design.pocket = 'Túi bình nước';
      expect(checkPocketConflict(design, 'Túi bình nước'), isNull);
      expect(checkPocketConflict(design, 'Không gắn'), isNull);
    });

    test('Phát hiện xung đột khi chọn hai túi cùng vị trí hông phải', () {
      final design = Design('Campus', pocket: 'Túi bình nước');
      final conflict = checkPocketConflict(design, 'Túi khóa kéo');

      expect(conflict, isNotNull);
      expect(conflict!.slot, AttachSlot.rightSide);
      expect(conflict.currentOption, 'Túi bình nước');
      expect(conflict.requestedOption, 'Túi khóa kéo');
      expect(conflict.message, contains('hông phải'));
    });

    test('Thay túi giải quyết xung đột và cập nhật đúng giá', () {
      final before = Design('Laptop', pocket: 'Túi bình nước');
      expect(calculatePrice(before).totalPrice, 530000);

      final after = resolvePocketConflict(before, 'Túi khóa kéo');
      expect(after.pocket, 'Túi khóa kéo');
      expect(checkPocketConflict(after, 'Túi khóa kéo'), isNull);
      expect(calculatePrice(after).totalPrice, 550000);
    });

    test('Phát hiện xung đột ở vị trí hông trái giữa Túi lưới và Cổng sạc USB', () {
      final design = Design('Campus', leftPocket: 'Túi lưới');
      final conflict = checkLeftPocketConflict(design, 'Cổng sạc USB');

      expect(conflict, isNotNull);
      expect(conflict!.slot, AttachSlot.leftSide);
      expect(conflict.currentOption, 'Túi lưới');
      expect(conflict.requestedOption, 'Cổng sạc USB');

      final resolved = resolveLeftPocketConflict(design, 'Cổng sạc USB');
      expect(resolved.leftPocket, 'Cổng sạc USB');
      expect(calculatePrice(resolved).totalPrice, 465000);
    });
  });
}

