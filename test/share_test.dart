import 'package:custom_backpack_designer/design.dart';
import 'package:custom_backpack_designer/share_helper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Tên Balo Mini không đổi khi chọn màu khác', () {
    final mini = Design('Mini', color: 'Navy');
    final restored = Design.fromJson(mini.toJson());
    expect(restored.model, 'Mini');
    expect(restored.product.name, 'Balo Mini');
    expect(formatDesignSummary(restored), contains('Balo Mini (12 lít)'));
    expect(formatDesignSummary(restored), contains('Navy'));
  });

  group('Chia sẻ thiết kế & đối chiếu cấu hình (Thành viên 3)', () {
    test('Bản tóm tắt chia sẻ khớp đầy đủ tên, mẫu, tùy chọn và tổng tiền', () {
      final design = Design(
        'Campus',
        name: 'Đi học nâng cấp',
        color: 'Navy',
        pocket: 'Túi khóa kéo',
        charm: true,
      );

      final summary = formatDesignSummary(design);
      expect(summary, contains('Đi học nâng cấp'));
      expect(summary, contains('Urban Patchwork (18 lít)'));
      expect(summary, contains('Navy'));
      expect(summary, contains('Túi khóa kéo'));
      expect(summary, contains('Móc khóa'));
      expect(summary, contains('475.000 đ'));
    });

    test('Bản tóm tắt so sánh nêu rõ hai cấu hình và mức chênh lệch', () {
      final a = Design('Campus', name: 'Bản A', pocket: 'Túi bình nước');
      final b = Design(
        'Campus',
        name: 'Bản B',
        pocket: 'Túi khóa kéo',
        charm: true,
      );

      final text = formatComparisonSummary(a, b);
      expect(text, contains('Bản A'));
      expect(text, contains('Bản B'));
      expect(text, contains('430.000 đ'));
      expect(text, contains('475.000 đ'));
      expect(text, contains('Chênh lệch: 45.000 đ'));
    });
  });
}

