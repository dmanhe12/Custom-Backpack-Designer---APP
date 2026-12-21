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

/// Kiểm tra quy tắc tương thích khi người dùng chọn túi hông phải mới.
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

/// Kiểm tra quy tắc tương thích khi người dùng chọn phụ kiện/túi hông trái mới.
CompatibilityConflict? checkLeftPocketConflict(
  Design design,
  String requestedLeftPocket,
) {
  if (requestedLeftPocket == design.leftPocket) return null;

  final current = design.product.leftPocketByName(design.leftPocket);
  final requested = design.product.leftPocketByName(requestedLeftPocket);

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

/// Áp dụng thao tác thay túi hông phải: loại bỏ túi cũ ở cùng vị trí và gắn túi mới.
Design resolvePocketConflict(Design design, String requestedPocket) {
  final updated = design.copy();
  updated.pocket = requestedPocket;
  return updated;
}

/// Áp dụng thao tác thay túi/cổng hông trái.
Design resolveLeftPocketConflict(Design design, String requestedLeftPocket) {
  final updated = design.copy();
  updated.leftPocket = requestedLeftPocket;
  return updated;
}
