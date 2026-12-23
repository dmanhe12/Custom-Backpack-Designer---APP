import 'dart:convert';

import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'design.dart';
import 'local_backup.dart';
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
  String displayName = '', email = '', address = '';
  bool notices = true;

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
    displayName = data['displayName'] ?? '';
    email = data['email'] ?? '';
    address = data['address'] ?? '';
    notices = data['notices'] ?? true;
    favorites.addAll(List<String>.from(data['favorites']).map(canonicalModel));
    for (final item in data['cart']) {
      cart.add(CartLine.fromJson(item));
    }
    orders.addAll(List<Map<String, dynamic>>.from(data['orders']));
  }

  Map<String, dynamic> toJson() => {
    'displayName': displayName,
    'email': email,
    'address': address,
    'notices': notices,
    'favorites': favorites.toList(),
    'cart': cart,
    'orders': orders,
  };

  void backupShop() => backup(storageKey, 'shop', {...toJson(), 'user': user});

  Future<void> save() async {
    final data = jsonEncode(toJson());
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
              if (shop.address.isNotEmpty)
                Text(
                  shop.address,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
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
                '${shop.quantity} balo · ${money(shop.total)}\nĐơn mô phỏng, không thu tiền hoặc giao hàng.'
                '${backupEnabled ? " Có sao lưu vào MySQL trên máy tính." : ""}',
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
      'address': shop.address,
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
                                ? line.design.product.name
                                : line.design.name,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${line.design.product.name} · ${line.design.color} · ${line.design.liters} lít',
                            style: const TextStyle(color: Color(0xff6b7280)),
                          ),
                          Text(
                            line.design.mini
                                ? '${line.design.pocketSummary} · ${line.design.accessorySummary}'
                                : '${line.design.pocket} · ${line.design.leftPocket} · ${line.design.accessorySummary}',
                            style: const TextStyle(
                              color: Color(0xff6b7280),
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            'Bên trong: ${line.design.interiorSummary}',
                            style: Theme.of(context).textTheme.bodySmall,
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
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            for (final order in shop.orders) OrderCard(order),
          ],
        ],
      ),
    ),
  );
}

class OrderCard extends StatelessWidget {
  const OrderCard(this.order, {super.key});
  final Map<String, dynamic> order;
  @override
  Widget build(BuildContext context) => Card(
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
        if ((order['address'] ?? '').isNotEmpty) Text(order['address']),
        for (final item in order['items'])
          ListTile(
            title: Text(
              "${item['qty']} × ${item['bag']['model']} · ${item['bag']['color']}",
            ),
            subtitle: Text(
              '${money(item['amount'])} · Bên trong: ${Design.fromJson(item['bag']).interiorSummary}',
            ),
          ),
      ],
    ),
  );
}
