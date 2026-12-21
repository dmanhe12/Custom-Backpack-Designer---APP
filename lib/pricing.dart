import 'design.dart';

/// Một dòng chi tiết trong bảng giá (giá gốc hoặc khoản phụ thu).
class PriceLineItem {
  const PriceLineItem({
    required this.label,
    required this.amount,
    this.slotLabel,
    this.isBase = false,
  });

  final String label;
  final int amount;
  final String? slotLabel;
  final bool isBase;
}

/// Kết quả tính giá dùng chung cho màn thiết kế và màn so sánh.
class PriceBreakdown {
  const PriceBreakdown({required this.basePrice, required this.surcharges});

  final int basePrice;
  final List<PriceLineItem> surcharges;

  int get surchargeTotal => surcharges.fold(0, (sum, item) => sum + item.amount);

  int get totalPrice => basePrice + surchargeTotal;

  List<PriceLineItem> get allLines => [
    PriceLineItem(label: 'Giá gốc', amount: basePrice, isBase: true),
    ...surcharges,
  ];

  /// Dạng Map giữ tương thích với bảng giá ở màn thiết kế và màn so sánh.
  Map<String, int> get asMap => {
    'Giá gốc': basePrice,
    for (final item in surcharges) item.label: item.amount,
  };
}

/// Một hạng mục chênh lệch giữa hai thiết kế hợp lệ.
class PriceDiffItem {
  const PriceDiffItem({
    required this.label,
    required this.amountA,
    required this.amountB,
  });

  final String label;
  final int amountA;
  final int amountB;

  int get delta => amountB - amountA;
}

class PriceComparison {
  const PriceComparison({
    required this.breakdownA,
    required this.breakdownB,
    required this.diffs,
  });

  final PriceBreakdown breakdownA;
  final PriceBreakdown breakdownB;
  final List<PriceDiffItem> diffs;

  int get absoluteDiff => (breakdownA.totalPrice - breakdownB.totalPrice).abs();
}

/// Hàm tính giá dùng chung cho toàn ứng dụng.
/// Đảm bảo thao tác thêm, bỏ và thay túi/phụ kiện luôn chỉ tính các tùy chọn hiện hành
/// (khi thay túi ở cùng vị trí gắn, phí của túi cũ tự động bị loại bỏ).
PriceBreakdown calculatePrice(Design design) {
  final product = productById(design.model);
  final surcharges = <PriceLineItem>[];

  if (design.size == 'S' || design.size == 'M' || design.size == 'L') {
    final sizeOption = sizeByName(design.size);
    if (sizeOption.surcharge != 0) {
      surcharges.add(
        PriceLineItem(
          label: 'Kích thước ${sizeOption.label}',
          amount: sizeOption.surcharge,
        ),
      );
    }
  } else {
    final deltaPct = ((design.effectiveScale - 1.0) * 100).round();
    final rawAdj = (deltaPct * 3000);
    final roundedAdj = (rawAdj / 5000).round() * 5000;
    if (roundedAdj != 0) {
      surcharges.add(
        PriceLineItem(
          label: 'Kích thước tùy chỉnh (${(design.effectiveScale * 100).round()}%)',
          amount: roundedAdj,
        ),
      );
    }
  }

  final colorOption = product.colorByName(design.color);
  if (colorOption.surcharge > 0) {
    surcharges.add(
      PriceLineItem(
        label: 'Màu ${colorOption.name}',
        amount: colorOption.surcharge,
      ),
    );
  }

  final accent = accentColorByName(design.accentColor);
  if (accent.surcharge > 0) {
    surcharges.add(
      PriceLineItem(
        label: 'Phối ngăn trước (${accent.name})',
        amount: accent.surcharge,
        slotLabel: AttachSlot.frontLower.label,
      ),
    );
  }

  final strap = strapColorByName(design.strapColor);
  if (strap.surcharge > 0) {
    surcharges.add(
      PriceLineItem(
        label: 'Quai đeo (${strap.name})',
        amount: strap.surcharge,
        slotLabel: AttachSlot.backPanel.label,
      ),
    );
  }

  final zipper = zipperByName(design.zipper);
  if (zipper.surcharge > 0) {
    surcharges.add(
      PriceLineItem(
        label: 'Khóa kéo ${zipper.name}',
        amount: zipper.surcharge,
      ),
    );
  }

  final zipLayout = zipperLayoutByName(design.zipperLayout);
  if (zipLayout.surcharge > 0) {
    surcharges.add(
      PriceLineItem(
        label: 'Vị trí khóa: ${zipLayout.name}',
        amount: zipLayout.surcharge,
        slotLabel: AttachSlot.frontLower.label,
      ),
    );
  }

  final mat = materialByName(design.material);
  if (mat.surcharge > 0) {
    surcharges.add(
      PriceLineItem(label: 'Chất liệu ${mat.name}', amount: mat.surcharge),
    );
  }

  final pocketOption = product.pocketByName(design.pocket);
  if (!pocketOption.isNone && pocketOption.surcharge > 0) {
    surcharges.add(
      PriceLineItem(
        label: pocketOption.name,
        amount: pocketOption.surcharge,
        slotLabel: pocketOption.slot?.label,
      ),
    );
  }

  final leftPocketOption = product.leftPocketByName(design.leftPocket);
  if (!leftPocketOption.isNone && leftPocketOption.surcharge > 0) {
    surcharges.add(
      PriceLineItem(
        label: leftPocketOption.name,
        amount: leftPocketOption.surcharge,
        slotLabel: leftPocketOption.slot?.label,
      ),
    );
  }

  void addAccessory(String id, bool enabled) {
    if (!enabled) return;
    final option = product.accessoryById(id);
    if (option != null && option.surcharge > 0) {
      surcharges.add(
        PriceLineItem(
          label: option.name,
          amount: option.surcharge,
          slotLabel: option.slot.label,
        ),
      );
    }
  }

  addAccessory('charm', design.charm);
  addAccessory('waterBottle', design.waterBottle);
  addAccessory('rainCover', design.rainCover);
  addAccessory('reflective', design.reflective);
  addAccessory('chestStrap', design.chestStrap);
  addAccessory('backZip', design.backZip);

  final stickerOpt = stickerByName(design.sticker);
  if (stickerOpt.surcharge > 0) {
    surcharges.add(
      PriceLineItem(
        label: 'Sticker ${stickerOpt.name}',
        amount: stickerOpt.surcharge,
        slotLabel: AttachSlot.frontLower.label,
      ),
    );
  }

  final trimmedMonogram = design.monogram.trim();
  if (trimmedMonogram.isNotEmpty) {
    surcharges.add(
      PriceLineItem(
        label: 'Thêu tên "${trimmedMonogram.toUpperCase()}"',
        amount: monogramSurcharge,
        slotLabel: AttachSlot.frontLower.label,
      ),
    );
  }

  return PriceBreakdown(basePrice: product.basePrice, surcharges: surcharges);
}

/// So sánh chi tiết giá giữa hai thiết kế và chỉ ra các khoản tạo nên chênh lệch.
PriceComparison comparePrices(Design a, Design b) {
  final breakdownA = calculatePrice(a);
  final breakdownB = calculatePrice(b);
  final mapA = breakdownA.asMap;
  final mapB = breakdownB.asMap;

  final keys = <String>{...mapA.keys, ...mapB.keys};
  final diffs = <PriceDiffItem>[
    for (final key in keys)
      if ((mapA[key] ?? 0) != (mapB[key] ?? 0))
        PriceDiffItem(
          label: key,
          amountA: mapA[key] ?? 0,
          amountB: mapB[key] ?? 0,
        ),
  ];

  return PriceComparison(
    breakdownA: breakdownA,
    breakdownB: breakdownB,
    diffs: diffs,
  );
}
