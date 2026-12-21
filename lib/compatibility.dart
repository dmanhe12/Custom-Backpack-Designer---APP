import 'design.dart';

/// Mô tả một xung đột vị trí gắn giữa hai tùy chọn trên balo.
class CompatibilityConflict {
  const CompatibilityConflict({
    required this.slot,
    required this.currentOption,
    required this.requestedOption,
  });

  final AttachSlot slot;
  final String currentOption;
  final String requestedOption;

  String get title => 'Vị trí ${slot.label.toLowerCase()} đã có túi';

  String get message =>
      '$currentOption và ${requestedOption.toLowerCase()} cùng dùng vị trí ${slot.label.toLowerCase()}. '
      'Thay túi hiện tại để gắn túi mới.';
}

/// Kiểm tra quy tắc tương thích khi người dùng chọn túi mới.
/// Trả về [CompatibilityConflict] nếu hai túi cùng chiếm một vị trí gắn [AttachSlot].
CompatibilityConflict? checkPocketConflict(
  Design design,
  String requestedPocket,
) {
  if (requestedPocket == design.pocket) return null;

  final current = design.product.pocketByName(design.pocket);
  final requested = design.product.pocketByName(requestedPocket);

  if (current.isNone || requested.isNone) return null;

  if (current.slot != null && current.slot == requested.slot) {
    return CompatibilityConflict(
      slot: current.slot!,
      currentOption: current.name,
      requestedOption: requested.name,
    );
  }

  return null;
}

/// Áp dụng thao tác thay túi: loại bỏ túi cũ ở cùng vị trí và gắn túi mới.
Design resolvePocketConflict(Design design, String requestedPocket) {
  final updated = design.copy();
  updated.pocket = requestedPocket;
  return updated;
}

