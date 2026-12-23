import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import 'design.dart';

/// Tạo bản tóm tắt cấu hình thiết kế để chia sẻ qua menu chia sẻ của điện thoại.
String formatDesignSummary(Design design) {
  final breakdown = calculatePrice(design);
  final title = design.name.trim().isEmpty
      ? 'Thiết kế ${design.product.name}'
      : design.name.trim();

  final buffer = StringBuffer()
    ..writeln('🎒 $title')
    ..writeln(
      'Mẫu cặp: ${design.product.name} (${design.liters} lít) · Size ${design.size}',
    )
    ..writeln('Chất liệu: ${design.material}')
    ..writeln(
      'Màu sắc: Thân ${design.color} · Ngăn trước ${design.accentColor} · Quai ${design.strapColor} · Khóa ${design.zipper} (${design.zipperLayout})',
    )
    ..writeln(
      'Ngăn trước: ${design.frontPosition} · ${(design.frontPocketScale * 100).round()}%',
    )
    ..writeln(
      design.mini
          ? design.pocketSummary
          : 'Túi hông phải: ${design.sideSummary(false)}\nHông trái: ${design.sideSummary(true)}',
    )
    ..writeln('Ngăn trong: ' + design.interiorSummary)
    ..writeln('Phụ kiện & Cá nhân hóa: ${design.accessorySummary}')
    ..writeln('--- Chi tiết giá ---');

  for (final line in breakdown.allLines) {
    final slotNote = line.slotLabel == null ? '' : ' (${line.slotLabel})';
    buffer.writeln('• ${line.label}$slotNote: ${money(line.amount)}');
  }

  buffer.write('Tổng cộng: ${money(breakdown.totalPrice)}');
  return buffer.toString();
}

/// Tạo bản tóm tắt so sánh hai thiết kế đã lưu.
String formatComparisonSummary(Design a, Design b) {
  String sides(Design d) => d.mini
      ? d.pocketSummary
      : 'Hông phải: ${d.pocket} | Hông trái: ${d.leftPocket}';
  final cmp = comparePrices(a, b);
  final nameA = a.name.trim().isEmpty ? a.product.name : a.name.trim();
  final nameB = b.name.trim().isEmpty ? b.product.name : b.name.trim();

  final buffer = StringBuffer()
    ..writeln('⚖️ So sánh thiết kế balo')
    ..writeln(
      '1) $nameA — ${a.product.name} (${a.liters} lít, ${a.material}) | Màu: ${a.color} | ${sides(a)} | Phụ kiện: ${a.accessorySummary} | Ngăn trong: ${a.interiorSummary} | Tổng: ${money(cmp.breakdownA.totalPrice)}',
    )
    ..writeln(
      '2) $nameB — ${b.product.name} (${b.liters} lít, ${b.material}) | Màu: ${b.color} | ${sides(b)} | Phụ kiện: ${b.accessorySummary} | Ngăn trong: ${b.interiorSummary} | Tổng: ${money(cmp.breakdownB.totalPrice)}',
    )
    ..writeln('Chênh lệch: ${money(cmp.absoluteDiff)}');

  if (cmp.diffs.isNotEmpty) {
    buffer.writeln('Khoản tạo nên chênh lệch:');
    for (final diff in cmp.diffs) {
      final sign = diff.delta > 0 ? '+' : '';
      buffer.writeln(
        '• ${diff.label}: ${money(diff.amountA)} vs ${money(diff.amountB)} ($sign${money(diff.delta)})',
      );
    }
  }

  return buffer.toString().trimRight();
}

/// Mở menu chia sẻ hệ thống; nếu nền tảng không hỗ trợ thì sao chép vào clipboard.
/// Trả về `true` nếu mở share sheet thành công, `false` nếu fallback sang clipboard.
Future<bool> shareTextWithFallback({
  required String text,
  required String subject,
}) async {
  try {
    await SharePlus.instance.share(ShareParams(text: text, subject: subject));
    return true;
  } catch (_) {
    await Clipboard.setData(ClipboardData(text: text));
    return false;
  }
}
