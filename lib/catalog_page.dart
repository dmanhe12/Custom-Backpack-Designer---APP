import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'design.dart';
import 'editor.dart';
import 'preview.dart';

class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key});
  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  final saved = <Design>[];
  Design? draft;
  SharedPreferences? prefs;
  final selected = <String>{};
  int tab = 0;
  bool ready = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  void storageWarning() {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không thể đọc hoặc ghi bộ nhớ thiết bị.'),
        ),
      );
    }
  }

  Future<void> load() async {
    try {
      prefs = await SharedPreferences.getInstance();
      final raw = prefs!.getString('backpack.designs.v1');
      if (raw != null) {
        final data = jsonDecode(raw);
        for (final item in data['saved']) {
          saved.add(Design.fromJson(item));
        }
        if (data['draft'] != null) draft = Design.fromJson(data['draft']);
      }
    } catch (_) {
      storageWarning();
    }
    if (mounted) setState(() => ready = true);
  }

  Future<void> pending = Future.value();
  void persist() {
    final snapshot = jsonEncode({
      'saved': saved.map((d) => d.toJson()).toList(),
      'draft': draft?.toJson(),
    });
    pending = pending.then((_) async {
      try {
        if (await prefs?.setString('backpack.designs.v1', snapshot) != true) {
          storageWarning();
        }
      } catch (_) {
        storageWarning();
      }
    });
  }

  void open(Design d) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Designer(
          d.copy(),
          onDraft: (v) {
            setState(() => draft = v.copy());
            persist();
          },
          onSave: (v) {
            setState(() {
              saved.removeWhere((s) => s.id == v.id);
              saved.insert(0, v.copy());
              draft = null;
              tab = 1;
            });
            persist();
          },
        ),
      ),
    );
  }

  Widget _draftBanner(Design currentDraft) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.secondaryContainer.withValues(alpha: 0.55),
      margin: const EdgeInsets.only(bottom: 16),
      child: ListTile(
        leading: const Icon(Icons.edit_note_rounded),
        title: Text('Bản nháp · ${currentDraft.model}'),
        subtitle: Text(
          '${currentDraft.color} · ${currentDraft.pocket} · ${money(currentDraft.total)}',
        ),
        trailing: FilledButton.tonal(
          onPressed: () => open(currentDraft),
          child: const Text('Tiếp tục'),
        ),
      ),
    );
  }

  Widget productCard(BackpackProduct p) {
    final previewDesign = Design(p.id, color: p.defaultColor);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final pocketCount = p.supportedPockets.where((item) => !item.isNone).length;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              ColoredBox(
                color: p.previewBgColor,
                child: SizedBox(
                  height: 196,
                  width: double.infinity,
                  child: BagPreview(previewDesign, -.45),
                ),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    child: Text(
                      '${p.liters} lít',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${p.name} · ${p.liters} lít',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  p.tagline,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  p.description,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (final c in p.supportedColors)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Tooltip(
                          message: c.name,
                          child: Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              color: c.color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.black12,
                                width: 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${p.supportedColors.length} màu · $pocketCount túi hông · ${p.supportedAccessories.length} phụ kiện',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Giá khởi điểm',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            'Từ ${money(p.basePrice)}',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () => open(previewDesign),
                      icon: const Icon(Icons.tune_rounded, size: 18),
                      label: const Text('Tự thiết kế'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tab == 0 ? 'Cửa hàng cặp' : 'Thiết kế của tôi')),
    bottomNavigationBar: NavigationBar(
      selectedIndex: tab,
      onDestinationSelected: (i) => setState(() => tab = i),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.storefront), label: 'Cửa hàng'),
        NavigationDestination(
          icon: Icon(Icons.bookmarks_outlined),
          label: 'Bộ sưu tập',
        ),
      ],
    ),
    body: !ready
        ? const Center(child: CircularProgressIndicator())
        : Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (tab == 0) ...[
                    if (draft != null) _draftBanner(draft!),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Chọn mẫu balo của bạn',
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tùy chỉnh màu thân, túi hông và phụ kiện theo nhu cầu với bảng giá cập nhật tức thì.',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                    LayoutBuilder(
                      builder: (_, box) {
                        final cards = [
                          for (final p in catalogProducts) productCard(p),
                        ];
                        return box.maxWidth < 640
                            ? Column(
                                children: [
                                  for (var i = 0; i < cards.length; i++) ...[
                                    cards[i],
                                    if (i < cards.length - 1)
                                      const SizedBox(height: 16),
                                  ],
                                ],
                              )
                            : Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (var i = 0; i < cards.length; i++) ...[
                                    Expanded(child: cards[i]),
                                    if (i < cards.length - 1)
                                      const SizedBox(width: 16),
                                  ],
                                ],
                              );
                      },
                    ),
                  ] else ...[
                    if (saved.isEmpty)
                      const Text(
                        'Chưa có thiết kế. Chọn một mẫu cặp ở cửa hàng và lưu lại để so sánh.',
                      ),
                    for (final d in saved)
                      Card(
                        child: ListTile(
                          leading: Checkbox(
                            value: selected.contains(d.id),
                            onChanged:
                                selected.length == 2 && !selected.contains(d.id)
                                ? null
                                : (v) => setState(() {
                                    if (v == true) {
                                      selected.add(d.id);
                                    } else {
                                      selected.remove(d.id);
                                    }
                                  }),
                          ),
                          title: Text(d.name),
                          subtitle: Text(
                            '${d.model} · ${d.color} · ${money(d.total)}',
                          ),
                          trailing: IconButton(
                            tooltip: 'Chỉnh sửa',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => open(d),
                          ),
                        ),
                      ),
                    if (saved.isNotEmpty)
                      FilledButton(
                        onPressed: selected.length == 2
                            ? () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => Comparison(
                                    saved
                                        .where((d) => selected.contains(d.id))
                                        .toList(),
                                  ),
                                ),
                              )
                            : null,
                        child: Text('So sánh (${selected.length}/2)'),
                      ),
                  ],
                ],
              ),
            ),
          ),
  );
}

class Comparison extends StatelessWidget {
  const Comparison(this.items, {super.key});
  final List<Design> items;
  @override
  Widget build(BuildContext context) {
    final a = items.first, b = items.last;
    final comparison = comparePrices(a, b);
    final mapA = comparison.breakdownA.asMap;
    final mapB = comparison.breakdownB.asMap;

    final rows = [
      ['Hạng mục', a.name, b.name],
      ['Mẫu', a.model, b.model],
      ['Dung tích', '${a.liters} lít', '${b.liters} lít'],
      ['Màu', a.color, b.color],
      ['Túi hông', a.pocket, b.pocket],
      ['Phụ kiện', a.accessorySummary, b.accessorySummary],
      for (final k in {...mapA.keys, ...mapB.keys})
        [k, money(mapA[k] ?? 0), money(mapB[k] ?? 0)],
      [
        'Tổng cộng',
        money(comparison.breakdownA.totalPrice),
        money(comparison.breakdownB.totalPrice),
      ],
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('So sánh thiết kế')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Table(
            border: TableBorder.all(color: Colors.black12),
            children: [
              for (var i = 0; i < rows.length; i++)
                TableRow(
                  decoration: i == 0 || i == rows.length - 1
                      ? BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest
                              .withValues(alpha: 0.45),
                        )
                      : null,
                  children: [
                    for (final val in rows[i])
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: Text(
                          val,
                          style: i == 0 || i == rows.length - 1
                              ? const TextStyle(fontWeight: FontWeight.w700)
                              : null,
                        ),
                      ),
                  ],
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 8),
            child: Text(
              'Chênh lệch: ${money(comparison.absoluteDiff)}',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          if (comparison.diffs.isNotEmpty) ...[
            Text(
              'Các khoản tạo nên chênh lệch:',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 6),
            for (final diff in comparison.diffs)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '• ${diff.label}: ${money(diff.amountA)} vs ${money(diff.amountB)} (${diff.delta > 0 ? '+' : ''}${money(diff.delta)})',
                ),
              ),
          ],
        ],
      ),
    );
  }
}
