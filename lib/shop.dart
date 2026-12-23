import 'dart:convert';
import 'dart:math';

import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'design.dart';
import 'preview.dart';

class CartLine {
  CartLine(this.design, [this.quantity = 1]);
  final Design design;
  int quantity;
  int get total => quantity * design.total;
  Map<String, dynamic> toJson() => {'bag': design.toJson(), 'qty': quantity};
  factory CartLine.fromJson(Map<String, dynamic> data) =>
      CartLine(Design.fromJson(data['bag']), data['qty']);
}

class Shop {
  String? user;
  String get storageKey => user == null ? key : 'shop.$user';
  final favorites = <String>{};
  final cart = <CartLine>[];
  final orders = <Map<String, dynamic>>[];
  int get total => cart.fold(0, (sum, line) => sum + line.total);
  int get quantity => cart.fold(0, (sum, line) => sum + line.quantity);
  static const key = 'packcraft.shop.v1';

  Future<void> load() async {
    final raw = Hive.isBoxOpen('packcraft')
        ? Hive.box<String>('packcraft').get(storageKey) ??
              (user == null
                  ? (await SharedPreferences.getInstance()).getString(key)
                  : null)
        : (await SharedPreferences.getInstance()).getString(storageKey);
    if (raw == null) return;
    final data = jsonDecode(raw);
    favorites.addAll(List<String>.from(data['favorites']));
    for (final item in data['cart']) {
      cart.add(CartLine.fromJson(item));
    }
    orders.addAll(List<Map<String, dynamic>>.from(data['orders']));
  }

  Future<void> save() async {
    final data = jsonEncode({
      'favorites': favorites.toList(),
      'cart': cart,
      'orders': orders,
    });
    if (Hive.isBoxOpen('packcraft')) {
      await Hive.box<String>('packcraft').put(storageKey, data);
      return;
    }
    if (!await (await SharedPreferences.getInstance()).setString(
      storageKey,
      data,
    )) {
      throw StateError('Storage unavailable');
    }
  }

  void add(Design design) {
    for (final item in cart) {
      if (item.design.sameConfig(design) && item.design.name == design.name) {
        item.quantity++;
        return;
      }
    }
    cart.add(CartLine(design.copy()));
  }
}

class ShopHome extends StatefulWidget {
  const ShopHome({super.key, required this.open, required this.browse});
  final ValueChanged<Design> open;
  final VoidCallback browse;
  @override
  State<ShopHome> createState() => _ShopHomeState();
}

class _ShopHomeState extends State<ShopHome> {
  static const _rose = Color(0xffd51243);
  static const _warmBg = Color(0xfff5efe8);
  static const _softGrey = Color(0xfff6f6f7);
  static const _ink = Color(0xff0f1115);
  static const _muted = Color(0xff6b7280);

  int limit = 500000;
  int index = 0;
  String activeTab = 'Tất cả';
  final cardColors = <String, String>{};
  final random = Random();

  List<Design> get options =>
      [
          for (final p in catalogProducts)
            for (final pocket in p.supportedPockets)
              for (final charm in [false, true])
                Design(p.id, pocket: pocket.name, charm: charm),
        ].where((d) => d.total <= limit).toList()
        ..sort((a, b) => b.total.compareTo(a.total));

  Widget _editorialPromo({
    required String badge,
    required String title,
    required String subtitle,
    required Color bg,
    required bool dark,
    required Design preview,
    required VoidCallback onTap,
  }) => InkWell(
    borderRadius: BorderRadius.circular(18),
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: dark
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xffe8e1d8),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: dark
                        ? _rose
                        : _rose.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(
                      color: dark ? Colors.white : _rose,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  style: TextStyle(
                    color: dark ? Colors.white : _ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: dark ? Colors.white70 : _muted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Khám phá',
                      style: TextStyle(
                        color: dark ? Colors.white : _ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 14,
                      color: dark ? Colors.white : _rose,
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(width: 86, height: 92, child: BagPreview(preview, -.45)),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final choices = options;
    final pick = choices[index];
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final categoryCounts = <String, int>{};
    for (final p in catalogProducts) {
      categoryCounts[p.category] = (categoryCounts[p.category] ?? 0) + 1;
    }

    IconData categoryIcon(String cat) => switch (cat) {
      'Đi học' => Icons.school_outlined,
      'Công sở' => Icons.laptop_mac_outlined,
      'Thể thao' => Icons.fitness_center_outlined,
      _ => Icons.terrain_outlined,
    };

    final tabProducts = activeTab == 'Tất cả'
        ? catalogProducts
        : catalogProducts.where((p) => p.category == activeTab).toList();

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 36),
          children: [
            // Dark editorial announcement strip
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: _ink,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: _rose,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: const Text(
                      'MỚI 2026',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'PackCraft Studio · Miễn phí thiết kế 3D, báo giá trực tiếp & kiểm tra xung đột',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

            // Editorial Hero Split Showcase
            LayoutBuilder(
              builder: (context, box) {
                final wide = box.maxWidth >= 820;
                final compact =
                    box.maxWidth < 580 ||
                    MediaQuery.textScalerOf(context).scale(16) > 18;

                final mainHero = ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: ColoredBox(
                    color: const Color(0xff121716),
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        AspectRatio(
                          aspectRatio: compact ? 1.45 : (wide ? 2.05 : 2.2),
                          child: Image.asset(
                            'assets/poster.png',
                            fit: BoxFit.cover,
                            alignment: Alignment.centerRight,
                            semanticLabel:
                                'Ba mẫu balo màu kem, xanh rêu và cam đất',
                          ),
                        ),
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.black.withValues(alpha: 0.80),
                                  Colors.black.withValues(alpha: 0.35),
                                  Colors.transparent,
                                ],
                                stops: const [0.0, 0.55, 1.0],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 14,
                          right: 14,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.18),
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.star_rounded,
                                  size: 14,
                                  color: Color(0xffffcd00),
                                ),
                                SizedBox(width: 4),
                                Text(
                                  '4.9 · 3D Studio',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.all(compact ? 20 : 32),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: compact ? 270 : 410,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'XƯỞNG THIẾT KẾ BALO 3D',
                                  style: TextStyle(
                                    color: Color(0xffff8aa5),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Hãy chọn balo\ntheo cách của bạn',
                                  style: TextStyle(
                                    fontSize: compact ? 26 : 38,
                                    height: 1.06,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -1.0,
                                    color: Colors.white,
                                  ),
                                ),
                                if (!compact) ...[
                                  const SizedBox(height: 10),
                                  Text(
                                    'Phối màu từng bộ phận, đổi chất liệu Da PU / Canvas, gắn túi hông & thêu tên trực tiếp trên mô hình 3D.',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.82,
                                      ),
                                      fontSize: 13.5,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 16),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 8,
                                  children: [
                                    FilledButton.icon(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: Colors.white,
                                        foregroundColor: _ink,
                                      ),
                                      onPressed: widget.browse,
                                      icon: const Icon(
                                        Icons.arrow_forward,
                                        size: 18,
                                      ),
                                      label: Text(
                                        'Xem ${catalogProducts.length} mẫu balo',
                                      ),
                                    ),
                                    if (!compact)
                                      OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: Colors.white,
                                          side: BorderSide(
                                            color: Colors.white.withValues(
                                              alpha: 0.45,
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 13,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                        ),
                                        onPressed: () =>
                                            widget.open(Design('Laptop')),
                                        icon: const Icon(
                                          Icons.threed_rotation,
                                          size: 18,
                                        ),
                                        label: const Text('Mở Studio 3D'),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );

                final promo1 = _editorialPromo(
                  badge: 'MẪU 3D NỔI BẬT',
                  title: 'Laptop 24L',
                  subtitle: 'Từ 490.000 đ · Da PU / Canvas',
                  bg: _ink,
                  dark: true,
                  preview: Design('Laptop', color: 'Navy'),
                  onTap: () => widget.open(Design('Laptop')),
                );
                final promo2 = _editorialPromo(
                  badge: 'PHIÊN BẢN THỂ THAO',
                  title: 'Balo Thể thao',
                  subtitle: 'Gọn nhẹ · Chống nước',
                  bg: _warmBg,
                  dark: false,
                  preview: Design('Thể thao', color: 'Rêu'),
                  onTap: () => widget.open(Design('Thể thao')),
                );

                if (wide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 7, child: mainHero),
                      const SizedBox(width: 14),
                      Expanded(
                        flex: 3,
                        child: Column(
                          children: [
                            promo1,
                            const SizedBox(height: 14),
                            promo2,
                          ],
                        ),
                      ),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    mainHero,
                    const SizedBox(height: 12),
                    promo1,
                  ],
                );
              },
            ),

            const SizedBox(height: 24),

            // Phối theo ngân sách (Ninico Deal Spotlight elevated)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xff1e1c1a) : _warmBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isDark ? Colors.white12 : const Color(0xffe5dcd1),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _rose,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'GỢI Ý THÔNG MINH',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Phối theo ngân sách',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      Text(
                        'Ngân sách tối đa: ${money(limit)}',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white10 : Colors.white,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Còn dư ${money(limit - pick.total)}',
                          style: const TextStyle(
                            color: Color(0xff1b6b43),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: limit.toDouble(),
                    min: 310000,
                    max: 800000,
                    divisions: 49,
                    onChanged: (v) => setState(() {
                      limit = v.round();
                      index = 0;
                    }),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 20,
                    runSpacing: 14,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        width: 154,
                        height: 154,
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white10 : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: BagPreview(pick, -.55),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${pick.model} · ${pick.liters} lít',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Màu ${pick.color} · ${pick.pocket}',
                            style: const TextStyle(color: _muted),
                          ),
                          if (pick.charm)
                            const Text(
                              'Kèm móc khóa trang trí',
                              style: TextStyle(color: _muted),
                            ),
                          const SizedBox(height: 6),
                          Text(
                            money(pick.total),
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: _rose,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton(
                                onPressed: () => widget.open(pick),
                                child: const Text('Chỉnh bản phối'),
                              ),
                              OutlinedButton.icon(
                                onPressed: choices.length < 2
                                    ? null
                                    : () => setState(
                                        () => index =
                                            (index +
                                                1 +
                                                random.nextInt(
                                                  choices.length - 1,
                                                )) %
                                            choices.length,
                                      ),
                                icon: const Icon(Icons.shuffle, size: 18),
                                label: const Text('Gợi ý khác'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // Danh mục nổi bật (Top Categories)
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'PHÂN LOẠI NỔI BẬT',
                        style: TextStyle(
                          color: _rose,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                      Text(
                        'Danh mục nổi bật',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: widget.browse,
                  child: const Text('Xem tất cả →'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final entry in categoryCounts.entries)
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => setState(() => activeTab = entry.key),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: activeTab == entry.key
                            ? (isDark
                                  ? _rose.withValues(alpha: 0.25)
                                  : const Color(0xfffff0f4))
                            : (isDark ? const Color(0xff1e1e22) : _softGrey),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: activeTab == entry.key
                              ? _rose
                              : (isDark
                                    ? Colors.white12
                                    : const Color(0xffebebeb)),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: isDark
                                ? Colors.white10
                                : Colors.white,
                            child: Icon(
                              categoryIcon(entry.key),
                              size: 20,
                              color: _rose,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.key,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                '0${entry.value} mẫu balo',
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 30),

            // Interactive Popular Products Grid (Ninico Product1 style!)
            Wrap(
              spacing: 12,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ĐƯỢC YÊU THÍCH',
                      style: TextStyle(
                        color: _rose,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                    Text(
                      'Sản phẩm nổi bật',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final tabName in [
                      'Tất cả',
                      ...categoryCounts.keys,
                    ])
                      ChoiceChip(
                        label: Text(tabName),
                        selected: activeTab == tabName,
                        onSelected: (_) =>
                            setState(() => activeTab = tabName),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (_, box) {
                final cols = box.maxWidth >= 960
                    ? 4
                    : box.maxWidth >= 620
                    ? 3
                    : 2;
                final cardW = (box.maxWidth - 14 * (cols - 1)) / cols;
                return Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    for (final p in tabProducts) ...[
                      Builder(
                        builder: (context) {
                          final activeColor =
                              cardColors[p.id] ?? p.defaultColor;
                          final previewDesign = Design(
                            p.id,
                            color: activeColor,
                          );
                          final is3D =
                              p.id == 'Laptop' ||
                              p.id == 'Thể thao' ||
                              p.id == 'Mint Green' ||
                              p.id == 'Pale Trail';
                          return SizedBox(
                            width: cardW,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () => widget.open(previewDesign),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xff1e1e22)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: isDark
                                        ? Colors.white12
                                        : const Color(0xffebebeb),
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      height: 168,
                                      width: double.infinity,
                                      color: isDark
                                          ? Colors.white10
                                          : _softGrey,
                                      child: Stack(
                                        children: [
                                          Positioned.fill(
                                            child: Padding(
                                              padding: const EdgeInsets.all(10),
                                              child: BagPreview(
                                                previewDesign,
                                                -.45,
                                              ),
                                            ),
                                          ),
                                          Positioned(
                                            top: 10,
                                            left: 10,
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: is3D
                                                    ? _ink
                                                    : Colors.white.withValues(
                                                        alpha: 0.92,
                                                      ),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                is3D ? 'MẪU 3D' : p.category,
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                  color: is3D
                                                      ? Colors.white
                                                      : _ink,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              for (final c
                                                  in p.supportedColors.take(4))
                                                GestureDetector(
                                                  onTap: () => setState(
                                                    () => cardColors[p.id] =
                                                        c.name,
                                                  ),
                                                  child: Container(
                                                    width: 16,
                                                    height: 16,
                                                    margin:
                                                        const EdgeInsets.only(
                                                          right: 5,
                                                        ),
                                                    padding:
                                                        const EdgeInsets.all(
                                                          1.5,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      border: Border.all(
                                                        color:
                                                            activeColor ==
                                                                c.name
                                                            ? _rose
                                                            : Colors.black12,
                                                        width:
                                                            activeColor ==
                                                                c.name
                                                            ? 1.8
                                                            : 1,
                                                      ),
                                                    ),
                                                    child: DecoratedBox(
                                                      decoration: BoxDecoration(
                                                        color: c.color,
                                                        shape: BoxShape.circle,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            p.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 15,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          Text(
                                            '${p.liters}L · ${p.category}',
                                            style: const TextStyle(
                                              color: _muted,
                                              fontSize: 11.5,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 6),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  money(p.basePrice),
                                                  style: const TextStyle(
                                                    color: _rose,
                                                    fontWeight: FontWeight.w900,
                                                    fontSize: 14,
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                              const Icon(
                                                Icons.arrow_forward_rounded,
                                                size: 16,
                                                color: _muted,
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                );
              },
            ),

            const SizedBox(height: 28),

            // Dark Editorial 3D Customizer Feature Banner
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: _ink,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Wrap(
                spacing: 24,
                runSpacing: 16,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'THIẾT KẾ 3D TRỰC TIẾP',
                          style: TextStyle(
                            color: Color(0xffff8aa5),
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Tự tay thiết kế từng chi tiết nhỏ nhất',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Xoay 360°, phóng to, kéo thả vị trí túi hông & cổng USB, đổi chất liệu Da PU / Canvas, thêu tên cá nhân và xuất ảnh 4 mặt.',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 13,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: () => widget.open(Design('Rolltop')),
                          icon: const Icon(Icons.auto_fix_high, size: 18),
                          label: const Text('Bắt đầu thiết kế ngay'),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 140,
                    height: 140,
                    child: BagPreview(Design('Rolltop', color: 'Gạch'), -.5),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Trust bar + clean brand footer
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xff1c1c20) : _softGrey,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Wrap(
                    spacing: 24,
                    runSpacing: 14,
                    alignment: WrapAlignment.spaceAround,
                    children: const [
                      _TrustItem(
                        icon: Icons.threed_rotation,
                        title: 'Xem trước 3D 360°',
                        subtitle: 'Xoay & phóng to mọi góc',
                      ),
                      _TrustItem(
                        icon: Icons.palette_outlined,
                        title: 'Phối màu từng phần',
                        subtitle: 'Canvas, Da PU & Chống nước',
                      ),
                      _TrustItem(
                        icon: Icons.verified_outlined,
                        title: 'Chống xung đột',
                        subtitle: 'Tự tính giá khi thay túi',
                      ),
                      _TrustItem(
                        icon: Icons.compare_arrows_rounded,
                        title: 'Lưu & So sánh',
                        subtitle: 'Lưu SQLite, đối chiếu & chia sẻ',
                      ),
                    ],
                  ),
                  const Divider(height: 28),
                  Text(
                    'PACKCRAFT STUDIO · Ứng dụng Thiết kế Balo 3D © 2026',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: isDark ? Colors.white54 : _muted,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrustItem extends StatelessWidget {
  const _TrustItem({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, color: const Color(0xffd51243), size: 22),
      const SizedBox(width: 10),
      Flexible(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
            ),
            Text(
              subtitle,
              style: const TextStyle(color: Color(0xff6b7280), fontSize: 11.5),
            ),
          ],
        ),
      ),
    ],
  );
}

class CartPage extends StatelessWidget {
  const CartPage({
    super.key,
    required this.shop,
    required this.update,
    required this.browse,
  });
  final Shop shop;
  final VoidCallback update, browse;

  Future<void> checkout(BuildContext context) async {
    var method = 'Khi nhận hàng';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => AlertDialog(
          title: const Text('Xác nhận đơn mô phỏng'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButton<String>(
                isExpanded: true,
                value: method,
                items: [
                  for (final option in ['Khi nhận hàng', 'Chuyển khoản thử'])
                    DropdownMenuItem(value: option, child: Text(option)),
                ],
                onChanged: (v) => refresh(() => method = v!),
              ),
              Text(
                '${shop.quantity} balo · ${money(shop.total)}\nĐơn chỉ lưu trên thiết bị, không thu tiền hoặc giao hàng.',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Quay lại'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Xác nhận'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    shop.orders.insert(0, {
      'method': method,
      'status': method == 'Khi nhận hàng'
          ? 'Chờ thanh toán'
          : 'Đã thanh toán mô phỏng',
      'date': DateTime.now().toLocal().toString().substring(0, 16),
      'total': shop.total,
      'items': [
        for (final item in shop.cart) {...item.toJson(), 'amount': item.total},
      ],
    });
    shop.cart.clear();
    update();
  }

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 860),
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          if (shop.cart.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    const Icon(
                      Icons.shopping_bag_outlined,
                      size: 46,
                      color: Color(0xffd51243),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Giỏ hàng đang trống.',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    FilledButton.tonal(
                      onPressed: browse,
                      child: const Text('Chọn balo'),
                    ),
                  ],
                ),
              ),
            ),
          for (final line in shop.cart)
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 82,
                      height: 104,
                      margin: const EdgeInsets.only(right: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xfff6f6f7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: BagPreview(line.design, -.5),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            line.design.name.isEmpty
                                ? line.design.model
                                : line.design.name,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${line.design.model} · ${line.design.color} · ${line.design.liters} lít',
                            style: const TextStyle(color: Color(0xff6b7280)),
                          ),
                          Text(
                            '${line.design.pocket} · ${line.design.leftPocket} · ${line.design.accessorySummary}',
                            style: const TextStyle(
                              color: Color(0xff6b7280),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            money(line.total),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: Color(0xffd51243),
                            ),
                          ),
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              IconButton(
                                tooltip: 'Giảm số lượng',
                                onPressed: () {
                                  if (--line.quantity == 0) {
                                    shop.cart.remove(line);
                                  }
                                  update();
                                },
                                icon: Icon(
                                  line.quantity == 1
                                      ? Icons.delete_outline
                                      : Icons.remove,
                                ),
                              ),
                              Text(
                                '${line.quantity}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Tăng số lượng',
                                onPressed: () {
                                  line.quantity++;
                                  update();
                                },
                                icon: const Icon(Icons.add),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (shop.cart.isNotEmpty)
            FilledButton(
              onPressed: () => checkout(context),
              child: Text('Đặt thử · ${money(shop.total)}'),
            ),
          if (shop.orders.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              'Đơn hàng mô phỏng',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            for (final order in shop.orders)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ExpansionTile(
                  title: Text(
                    money(order['total']),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    [
                      order['date'],
                      order['method'],
                      order['status'],
                    ].whereType<String>().join(' · '),
                  ),
                  children: [
                    for (final item in order['items'])
                      ListTile(
                        title: Text(
                          "${item['qty']} × ${item['bag']['model']} · ${item['bag']['color']}",
                        ),
                        subtitle: Text(money(item['amount'])),
                      ),
                  ],
                ),
              ),
          ],
        ],
      ),
    ),
  );
}
