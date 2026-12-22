import 'dart:convert';

import 'package:hive_ce/hive.dart';

import 'dart:math';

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
  int limit = 500000;
  int index = 0;
  final random = Random();
  List<Design> get options =>
      [
          for (final p in catalogProducts)
            for (final pocket in p.supportedPockets)
              for (final charm in [false, true])
                Design(p.id, pocket: pocket.name, charm: charm),
        ].where((d) => d.total <= limit).toList()
        ..sort((a, b) => b.total.compareTo(a.total));
  @override
  Widget build(BuildContext context) {
    final choices = options;
    final pick = choices[index];
    final theme = Theme.of(context);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1060),
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: ColoredBox(
                color: const Color(0xff102f20),
                child: LayoutBuilder(
                  builder: (context, box) {
                    final compact =
                        box.maxWidth < 660 ||
                        MediaQuery.textScalerOf(context).scale(16) > 18;
                    final intro = Padding(
                      padding: EdgeInsets.all(
                        compact ? 20 : box.maxWidth * .032,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hãy chọn balo\ntheo cách của bạn',
                            style: TextStyle(
                              fontSize: compact ? 28 : box.maxWidth * .037,
                              height: 1.08,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1.6,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xffe3efac),
                              foregroundColor: const Color(0xff193f35),
                            ),
                            onPressed: widget.browse,
                            icon: const Icon(Icons.arrow_forward),
                            label: Text(
                              'Xem ${catalogProducts.length} mẫu balo',
                            ),
                          ),
                        ],
                      ),
                    );

                    final poster = AspectRatio(
                      aspectRatio: compact ? 1.7 : 3,
                      child: Image.asset(
                        'assets/poster.png',
                        fit: BoxFit.cover,
                        alignment: Alignment.centerRight,
                        semanticLabel:
                            'Ba mẫu balo màu kem, xanh rêu và cam đất',
                      ),
                    );
                    if (compact) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [poster, intro],
                      );
                    }
                    return Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        poster,
                        SizedBox(width: box.maxWidth * .41, child: intro),
                      ],
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'Phối theo ngân sách',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Tối đa ${money(limit)}',
                      style: theme.textTheme.titleMedium,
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
                    Wrap(
                      spacing: 18,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: 150,
                          height: 145,
                          child: BagPreview(pick, -.55),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${pick.model} · ${pick.liters} lít',
                              style: theme.textTheme.titleLarge,
                            ),
                            Text('Màu ${pick.color} · ${pick.pocket}'),
                            if (pick.charm) const Text('Kèm móc khóa'),
                            Text(
                              money(pick.total),
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text('Còn dư ${money(limit - pick.total)}'),
                          ],
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton(
                          onPressed: () => widget.open(pick),
                          child: const Text('Chỉnh bản phối'),
                        ),
                        TextButton.icon(
                          onPressed: choices.length < 2
                              ? null
                              : () => setState(
                                  () => index =
                                      (index +
                                          1 +
                                          random.nextInt(choices.length - 1)) %
                                      choices.length,
                                ),
                          icon: const Icon(Icons.shuffle),
                          label: const Text('Gợi ý khác'),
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
  }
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
      constraints: const BoxConstraints(maxWidth: 800),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (shop.cart.isEmpty) ...[
            const Text('Giỏ hàng đang trống.'),
            TextButton(onPressed: browse, child: const Text('Chọn balo')),
          ],
          for (final line in shop.cart)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    SizedBox(
                      width: 78,
                      height: 112,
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
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            '${line.design.model} · ${line.design.color} · ${line.design.liters} lít',
                          ),
                          Text(
                            '${line.design.pocket} · ${line.design.leftPocket} · ${line.design.accessorySummary}',
                          ),
                          Text(
                            money(line.total),
                            style: const TextStyle(fontWeight: FontWeight.bold),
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
                              Text('${line.quantity}'),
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
              style: Theme.of(context).textTheme.titleLarge,
            ),
            for (final order in shop.orders)
              ExpansionTile(
                title: Text(money(order['total'])),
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
          ],
        ],
      ),
    ),
  );
}
