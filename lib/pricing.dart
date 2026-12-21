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

  final colorOption = product.colorByName(design.color);
  if (colorOption.surcharge > 0) {
    surcharges.add(
      PriceLineItem(
        label: 'Màu ${colorOption.name}',
        amount: colorOption.surcharge,
      ),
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

  if (design.charm) {
    final charmOption = product.accessoryById('charm');
    if (charmOption != null && charmOption.surcharge > 0) {
      surcharges.add(
        PriceLineItem(
          label: charmOption.name,
          amount: charmOption.surcharge,
          slotLabel: charmOption.slot.label,
        ),
      );
    }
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
