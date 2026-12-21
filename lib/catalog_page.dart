import 'package:material_ui/material_ui.dart';

import 'design.dart';
import 'editor.dart';
import 'preview.dart';
import 'share_helper.dart';
import 'storage_service.dart';

class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key});
  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  final saved = <Design>[];
  final storage = StorageService();
  Design? draft;
  final selected = <String>{};
  final previewColors = <String, String>{};
  String searchQuery = '';
  String selectedCategory = 'Tất cả';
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
      await storage.init();
      final state = await storage.load();
      saved
        ..clear()
        ..addAll(state.saved);
      draft = state.draft;
    } catch (_) {
      storageWarning();
    }
    if (mounted) setState(() => ready = true);
  }

  Future<void> pending = Future.value();
  void persist() {
    final savedSnapshot = saved.map((d) => d.copy()).toList();
    final draftSnapshot = draft?.copy();
    pending = pending.then((_) async {
      try {
        final ok = await storage.saveAll(
          saved: savedSnapshot,
          draft: draftSnapshot,
        );
        if (!ok) storageWarning();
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

  Future<void> _shareDesign(Design d) async {
    final summary = formatDesignSummary(d);
    final openedSheet = await shareTextWithFallback(
      text: summary,
      subject: d.name.isEmpty ? 'Thiết kế ${d.model}' : d.name,
    );
    if (!openedSheet && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã sao chép bản tóm tắt thiết kế để chia sẻ.'),
        ),
      );
    }
  }

  Future<void> _deleteDesign(Design d) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa thiết kế'),
        content: Text('Bạn có chắc muốn xóa thiết kế "${d.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      saved.removeWhere((item) => item.id == d.id);
      selected.remove(d.id);
    });
    persist();
  }

  List<BackpackProduct> get _filteredProducts {
    final q = searchQuery.trim().toLowerCase();
    return catalogProducts.where((p) {
      final matchCategory =
          selectedCategory == 'Tất cả' ||
          (selectedCategory == 'Đi học (18L)' && p.id == 'Campus') ||
          (selectedCategory == 'Laptop (24L)' && p.id == 'Laptop');
      final matchQuery =
          q.isEmpty ||
          p.name.toLowerCase().contains(q) ||
          p.tagline.toLowerCase().contains(q) ||
          p.description.toLowerCase().contains(q);
      return matchCategory && matchQuery;
    }).toList();
  }

  Widget _heroBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xff173f33), Color(0xff256451)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Text(
              'PACKCRAFT STUDIO · BỘ SƯU TẬP 2026',
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.6,
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Tự thiết kế chiếc balo chuẩn gu của bạn',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Chọn phom dáng, phối 4 tông màu, gắn túi hông & phụ kiện — xem 3D xoay mượt và báo giá minh bạch từng khoản.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.88),
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: const [
              _HeroBadge(icon: Icons.threed_rotation, label: 'Xem trước 3D'),
              _HeroBadge(icon: Icons.palette_outlined, label: '4 màu thời trang'),
              _HeroBadge(
                icon: Icons.verified_outlined,
                label: 'Kiểm tra tương thích',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _draftBanner(Design currentDraft) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: const Color(0xffedf4f0),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scheme.primary.withValues(alpha: 0.35)),
      ),
      margin: const EdgeInsets.only(bottom: 18),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: scheme.primary.withValues(alpha: 0.14),
          child: Icon(Icons.edit_note_rounded, color: scheme.primary),
        ),
        title: Text(
          'Bản nháp · ${currentDraft.model}',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          'Màu ${currentDraft.color} · ${currentDraft.pocket} · ${money(currentDraft.total)}',
        ),
        trailing: FilledButton.tonal(
          onPressed: () => open(currentDraft),
          child: const Text('Tiếp tục'),
        ),
      ),
    );
  }

  Widget _searchAndFilterBar() {
    const categories = ['Tất cả', 'Đi học (18L)', 'Laptop (24L)'];
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            decoration: InputDecoration(
              hintText: 'Tìm mẫu balo Campus, Laptop...',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: Theme.of(
                    context,
                  ).colorScheme.outlineVariant.withValues(alpha: 0.7),
                ),
              ),
            ),
            onChanged: (v) => setState(() => searchQuery = v),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final cat in categories)
                ChoiceChip(
                  label: Text(cat),
                  selected: selectedCategory == cat,
                  onSelected: (_) => setState(() => selectedCategory = cat),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _addonPriceStrip() {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final addons = [
      for (final p in defaultPockets)
        if (!p.isNone) (p.name, p.slot?.label ?? '', p.surcharge),
      for (final a in defaultAccessories) (a.name, a.slot.label, a.surcharge),
    ];

    return Container(
      margin: const EdgeInsets.only(top: 22),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.local_offer_outlined, size: 18, color: scheme.primary),
              const SizedBox(width: 8),
              Text(
                'Bảng phụ thu tùy chọn nâng cấp',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final item in addons)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xfff7f5f0),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${item.$1} (${item.$2}): +${money(item.$3)}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget productCard(BackpackProduct p) {
    final activeColor = previewColors[p.id] ?? p.defaultColor;
    final previewDesign = Design(p.id, color: activeColor);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isBestSeller = p.id == 'Campus';
    final rating = isBestSeller ? '4.9 ★ (128)' : '4.8 ★ (96)';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              Container(
                height: 215,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      p.previewBgColor,
                      p.previewBgColor.withValues(alpha: 0.55),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: BagPreview(previewDesign, -.45),
              ),
              Positioned(
                top: 12,
                left: 12,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: isBestSeller
                        ? const Color(0xffc86d51)
                        : const Color(0xff2c5282),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    child: Text(
                      isBestSeller ? 'Bán chạy' : 'Công sở & Laptop',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.92),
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
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 10,
                right: 12,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.threed_rotation,
                          size: 13,
                          color: Colors.white,
                        ),
                        SizedBox(width: 4),
                        Text(
                          '3D',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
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
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${p.name} · ${p.liters} lít',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      rating,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: const Color(0xffb7791f),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  p.tagline,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  p.description,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text(
                      'Thử màu:',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 8),
                    for (final c in p.supportedColors)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Tooltip(
                          message: c.name,
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () =>
                                setState(() => previewColors[p.id] = c.name),
                            child: Container(
                              width: 22,
                              height: 22,
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: activeColor == c.name
                                      ? scheme.primary
                                      : Colors.black12,
                                  width: activeColor == c.name ? 2 : 1,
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
                        ),
                      ),
                    Expanded(
                      child: Text(
                        activeColor,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.end,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),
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
                              color: scheme.primary,
                              fontWeight: FontWeight.w800,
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
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final filtered = _filteredProducts;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: scheme.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.backpack_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tab == 0 ? 'Cửa hàng cặp' : 'Thiết kế của tôi',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                Text(
                  'PackCraft Studio',
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          if (tab == 0 && saved.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton.icon(
                onPressed: () => setState(() => tab = 1),
                icon: const Icon(Icons.bookmarks_outlined, size: 18),
                label: Text('${saved.length} đã lưu'),
              ),
            ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront),
            label: 'Cửa hàng',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: saved.isNotEmpty,
              label: Text('${saved.length}'),
              child: const Icon(Icons.bookmarks_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: saved.isNotEmpty,
              label: Text('${saved.length}'),
              child: const Icon(Icons.bookmarks),
            ),
            label: 'Bộ sưu tập',
          ),
        ],
      ),
      body: !ready
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 980),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                  children: [
                    if (tab == 0) ...[
                      if (draft != null) _draftBanner(draft!),
                      _heroBanner(),
                      _searchAndFilterBar(),
                      if (filtered.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 32),
                          child: Center(
                            child: Text(
                              'Không tìm thấy mẫu balo phù hợp với từ khóa.',
                            ),
                          ),
                        )
                      else
                        LayoutBuilder(
                          builder: (_, box) {
                            final cards = [
                              for (final p in filtered) productCard(p),
                            ];
                            return box.maxWidth < 660 || cards.length == 1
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                      _addonPriceStrip(),
                    ] else ...[
                      if (draft != null) _draftBanner(draft!),
                      if (saved.isEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.backpack_outlined,
                                  size: 48,
                                  color: scheme.primary.withValues(alpha: 0.6),
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'Chưa có thiết kế. Chọn một mẫu cặp ở cửa hàng và lưu lại để so sánh.',
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 14),
                                FilledButton.tonal(
                                  onPressed: () => setState(() => tab = 0),
                                  child: const Text('Khám phá cửa hàng'),
                                ),
                              ],
                            ),
                          ),
                        )
                      else ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            'Đã lưu ${saved.length} thiết kế · Tích chọn 2 bản để so sánh chi tiết',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ),
                        for (final d in saved)
                          Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                              child: Row(
                                children: [
                                  Checkbox(
                                    value: selected.contains(d.id),
                                    onChanged:
                                        selected.length == 2 &&
                                            !selected.contains(d.id)
                                        ? null
                                        : (v) => setState(() {
                                            if (v == true) {
                                              selected.add(d.id);
                                            } else {
                                              selected.remove(d.id);
                                            }
                                          }),
                                  ),
                                  Container(
                                    width: 64,
                                    height: 68,
                                    margin: const EdgeInsets.only(right: 12),
                                    decoration: BoxDecoration(
                                      color: d.product.previewBgColor,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: BagPreview(d, -.45),
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          d.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${d.model} (${d.liters} lít) · ${d.color} · ${d.pocket}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: scheme.onSurfaceVariant,
                                              ),
                                        ),
                                        Text(
                                          'Phụ kiện: ${d.accessorySummary}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: scheme.onSurfaceVariant,
                                              ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          money(d.total),
                                          style: TextStyle(
                                            color: scheme.primary,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            tooltip: 'Chia sẻ',
                                            icon: const Icon(
                                              Icons.share_outlined,
                                            ),
                                            onPressed: () => _shareDesign(d),
                                          ),
                                          IconButton(
                                            tooltip: 'Chỉnh sửa',
                                            icon: const Icon(
                                              Icons.edit_outlined,
                                            ),
                                            onPressed: () => open(d),
                                          ),
                                          IconButton(
                                            tooltip: 'Xóa',
                                            icon: const Icon(
                                              Icons.delete_outline,
                                            ),
                                            onPressed: () => _deleteDesign(d),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: FilledButton.icon(
                            onPressed: selected.length == 2
                                ? () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => Comparison(
                                        saved
                                            .where(
                                              (d) => selected.contains(d.id),
                                            )
                                            .toList(),
                                      ),
                                    ),
                                  )
                                : null,
                            icon: const Icon(Icons.compare_arrows_rounded),
                            label: Text('So sánh (${selected.length}/2)'),
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
    );
  }
}

class _HeroBadge extends StatelessWidget {
  const _HeroBadge({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.white),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    ),
  );
}

class Comparison extends StatelessWidget {
  const Comparison(this.items, {super.key});
  final List<Design> items;

  Future<void> _shareComparison(BuildContext context, Design a, Design b) async {
    final summary = formatComparisonSummary(a, b);
    final openedSheet = await shareTextWithFallback(
      text: summary,
      subject: 'So sánh ${a.name} và ${b.name}',
    );
    if (!openedSheet && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã sao chép bảng so sánh thiết kế để chia sẻ.'),
        ),
      );
    }
  }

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
      appBar: AppBar(
        title: const Text('So sánh thiết kế'),
        actions: [
          IconButton(
            tooltip: 'Chia sẻ so sánh',
            icon: const Icon(Icons.share_outlined),
            onPressed: () => _shareComparison(context, a, b),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              for (final item in [a, b])
                Expanded(
                  child: Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          SizedBox(height: 110, child: BagPreview(item, -.45)),
                          const SizedBox(height: 6),
                          Text(
                            item.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '${item.model} · ${money(item.total)}',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Table(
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
          ),
          Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 8),
            child: Text(
              'Chênh lệch: ${money(comparison.absoluteDiff)}',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          if (comparison.diffs.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Các khoản tạo nên chênh lệch',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final diff in comparison.diffs)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          '• ${diff.label}: ${money(diff.amountA)} vs ${money(diff.amountB)} (${diff.delta > 0 ? '+' : ''}${money(diff.delta)})',
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
