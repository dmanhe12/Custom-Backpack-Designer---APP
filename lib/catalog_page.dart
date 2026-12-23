import 'shop.dart';
import 'account.dart';

import 'package:material_ui/material_ui.dart';

import 'design.dart';
import 'editor.dart';
import 'preview.dart';
import 'share_helper.dart';
import 'storage_service.dart';

class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key, required this.toggleTheme});
  final VoidCallback toggleTheme;
  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  final saved = <Design>[];
  final storage = StorageService();
  Design? draft;
  final selected = <String>{};
  Design? editing;
  String searchQuery = '';
  String selectedCategory = 'Tất cả';
  int tab = 3;
  Shop shop = Shop();
  Future<void> account() async {
    final logout = shop.user != null;
    final user = logout ? null : await accountDialog(context);
    if (!mounted || (!logout && user == null)) return;
    setState(() => ready = false);
    await pending;
    try {
      final next = Shop()..user = user;
      await next.load();
      if (mounted) {
        setState(() {
          shop = next;
          likedOnly = false;
        });
      }
    } catch (_) {
      storageWarning();
    }
    if (mounted) setState(() => ready = true);
  }

  bool likedOnly = false;
  String sort = 'Mặc định';
  int? maxPrice;
  int? minCapacity;
  String? filterColor;
  final search = TextEditingController();
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void updateShop() {
    setState(() {});
    pending = pending.then((_) async {
      try {
        await shop.save();
      } catch (_) {
        storageWarning();
      }
    });
  }

  void addCart(Design design) {
    shop.add(design);
    updateShop();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Đã thêm ${design.model} vào giỏ'),
          action: SnackBarAction(
            label: 'Xem giỏ',
            onPressed: () => setState(() => tab = 4),
          ),
        ),
      );
  }

  void browse() => setState(() => tab = 0);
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
    try {
      await shop.load();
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
    setState(() {
      editing = d.copy();
      tab = 1;
    });
  }

  void showProduct(BackpackProduct product) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 180,
                color: product.previewBgColor,
                child: BagPreview(Design(product.id), -.45),
              ),
              const SizedBox(height: 12),
              Text(
                product.name,
                style: Theme.of(sheet).textTheme.headlineSmall,
              ),
              Text(
                '${product.liters} lít · Màu ${product.defaultColor} · ${money(product.basePrice)}',
              ),
              const SizedBox(height: 8),
              Text(product.description),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  Navigator.pop(sheet);
                  open(Design(product.id));
                },
                child: const Text('Tùy chỉnh mẫu này'),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(sheet);
                  addCart(Design(product.id));
                },
                icon: const Icon(Icons.shopping_bag_outlined),
                label: const Text('Thêm vào giỏ'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget studio() {
    final design = editing;
    if (design == null) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (draft != null) _draftBanner(draft!),
          Text(
            'Chọn dáng cặp để bắt đầu',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          for (final p in catalogProducts)
            Card(
              child: ListTile(
                leading: SizedBox(
                  width: 54,
                  height: 54,
                  child: BagPreview(Design(p.id), -.45),
                ),
                title: Text(p.name),
                subtitle: Text('${p.liters} lít · ${money(p.basePrice)}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => open(
                  Design(p.id).schoolAsset != null
                      ? Design(p.id)
                      : Design(
                          p.id,
                          pocket: 'Túi bình nước',
                          accentColor: 'Cát',
                        ),
                ),
              ),
            ),
        ],
      );
    }
    return Designer(
      design,
      key: ObjectKey(design),
      onChooseModel: () => setState(() => editing = null),
      onSwitchModel: (modelId) {
        final switched = Design(
          modelId,
          id: design.id,
          name: design.name,
          size: design.size,
          sizeScale: design.sizeScale,
          frontPosition: design.frontPosition,
          frontPocketScale: design.frontPocketScale,
          frontPocket: design.frontPocket || design.zipperLayout != 'Cơ bản',
          leftTint: design.leftTint,
          rightTint: design.rightTint,
          leftPocketScale: design.leftPocketScale,
          rightPocketScale: design.rightPocketScale,
          sidePocketScale: design.sidePocketScale,
          strapWidthScale: design.strapWidthScale,
          color:
              productById(modelId).supportedColors
                  .any((c) => c.name == design.color)
              ? design.color
              : null,
          accentColor: design.accentColor,
          strapColor: design.strapColor,
          zipper: design.zipper,
          zipperLayout: design.zipperLayout,
          material: design.material,
          pocket: design.pocket,
          pocketPos: design.pocketPos,
          leftPocket: design.leftPocket,
          leftPocketPos: design.leftPocketPos,
          swapSides: design.swapSides,
          charm: design.charm,
          charmId: design.charmId,
          charmPos: design.charmPos,
          waterBottle: design.waterBottle,
          rainCover: design.rainCover,
          reflective: design.reflective,
          chestStrap: design.chestStrap,
          backZip: design.backZip,
          sticker: design.sticker,
          monogram: design.monogram,
          monogramColor: design.monogramColor,
        );
        setState(() {
          editing = switched;
          draft = switched.copy();
        });
        persist();
      },
      onCart: addCart,
      onDraft: (v) {
        setState(() => draft = v.copy());
        persist();
      },
      onSave: (v) {
        setState(() {
          saved.removeWhere((s) => s.id == v.id);
          saved.insert(0, v.copy());
          editing = null;
          draft = null;
          tab = 2;
        });
        persist();
      },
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
    final results = catalogProducts.where((p) {
      if (likedOnly && !shop.favorites.contains(p.id)) return false;
      if (maxPrice != null && p.basePrice > maxPrice!) return false;
      if (minCapacity != null && p.liters < minCapacity!) return false;
      if (filterColor != null && p.defaultColor != filterColor) return false;
      final matchCategory =
          selectedCategory == 'Tất cả' || p.category == selectedCategory;
      final matchQuery =
          q.isEmpty ||
          p.name.toLowerCase().contains(q) ||
          p.tagline.toLowerCase().contains(q) ||
          p.description.toLowerCase().contains(q);
      return matchCategory && matchQuery;
    }).toList();
    if (sort == 'Giá tăng') {
      results.sort((a, b) => a.basePrice.compareTo(b.basePrice));
    }
    if (sort == 'Giá giảm') {
      results.sort((a, b) => b.basePrice.compareTo(a.basePrice));
    }
    return results;
  }

  Widget _draftBanner(Design currentDraft) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.surfaceContainer,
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
    final categories = {'Tất cả', for (final p in catalogProducts) p.category};
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: search,
            decoration: InputDecoration(
              hintText: 'Tìm theo tên hoặc kiểu balo',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surface,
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
                  color: Theme.of(context).colorScheme.outlineVariant
                      .withValues(alpha: 0.7),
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
              FilterChip(
                label: const Text('Yêu thích'),
                selected: likedOnly,
                onSelected: (v) => setState(() => likedOnly = v),
              ),
              for (final cat in categories)
                ChoiceChip(
                  label: Text(cat),
                  selected: selectedCategory == cat,
                  onSelected: (_) => setState(() => selectedCategory = cat),
                ),
            ],
          ),
          Wrap(
            spacing: 10,
            children: [
              PopupMenuButton<String>(
                onSelected: (v) => setState(() => sort = v),
                itemBuilder: (_) => [
                  for (final v in ['Mặc định', 'Giá tăng', 'Giá giảm'])
                    PopupMenuItem(value: v, child: Text(v)),
                ],
                child: Chip(label: Text(sort), avatar: const Icon(Icons.sort)),
              ),
              PopupMenuButton<int>(
                onSelected: (v) => setState(() => maxPrice = v == 0 ? null : v),
                itemBuilder: (_) => [
                  for (final v in [0, 400000, 500000, 600000])
                    PopupMenuItem(
                      value: v,
                      child: Text(v == 0 ? 'Mọi mức giá' : 'Đến ${money(v)}'),
                    ),
                ],
                child: Chip(
                  label: Text(
                    maxPrice == null ? 'Giá' : '≤ ${money(maxPrice!)}',
                  ),
                ),
              ),
              PopupMenuButton<int>(
                onSelected: (v) =>
                    setState(() => minCapacity = v == 0 ? null : v),
                itemBuilder: (_) => [
                  for (final v in [0, 18, 24, 26])
                    PopupMenuItem(
                      value: v,
                      child: Text(v == 0 ? 'Mọi dung tích' : 'Từ $v lít'),
                    ),
                ],
                child: Chip(
                  label: Text(
                    minCapacity == null ? 'Dung tích' : '≥ $minCapacity L',
                  ),
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (v) =>
                    setState(() => filterColor = v == 'Tất cả' ? null : v),
                itemBuilder: (_) => [
                  for (final v in [
                    'Tất cả',
                    ...schoolColors.map((c) => c.name),
                  ])
                    PopupMenuItem(value: v, child: Text(v)),
                ],
                child: Chip(label: Text(filterColor ?? 'Màu')),
              ),
              TextButton(
                onPressed: () {
                  search.clear();
                  setState(() {
                    searchQuery = '';
                    selectedCategory = 'Tất cả';
                    likedOnly = false;
                    maxPrice = null;
                    minCapacity = null;
                    filterColor = null;
                    sort = 'Mặc định';
                  });
                },
                child: const Text('Đặt lại'),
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
        color: scheme.surface,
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
              Expanded(
                child: Text(
                  'Phụ thu tùy chọn',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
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
                    color: scheme.surfaceContainer,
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
    final activeColor = p.defaultColor;
    final previewDesign = Design(p.id, color: activeColor);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final is3D =
        p.id == 'Laptop' ||
        p.id == 'Thể thao' ||
        p.id == 'Mint Green' ||
        p.id == 'Pale Trail';
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              Container(
                height: 205,
                width: double.infinity,
                color: isDark ? Colors.white10 : const Color(0xfff6f6f7),
                padding: const EdgeInsets.all(10),
                child: BagPreview(previewDesign, -.45),
              ),
              Positioned(
                right: 10,
                top: 10,
                child: IconButton.filledTonal(
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.9),
                    foregroundColor: shop.favorites.contains(p.id)
                        ? const Color(0xffd51243)
                        : const Color(0xff333333),
                  ),
                  tooltip: 'Yêu thích ${p.name}',
                  onPressed: () {
                    if (!shop.favorites.add(p.id)) shop.favorites.remove(p.id);
                    updateShop();
                  },
                  icon: Icon(
                    shop.favorites.contains(p.id)
                        ? Icons.favorite
                        : Icons.favorite_border,
                    size: 19,
                  ),
                ),
              ),
              Positioned(
                top: 12,
                left: 12,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        p.category,
                        style: const TextStyle(
                          color: Color(0xff111111),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (is3D) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xff0f1115),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'MẪU 3D',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ],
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
                    for (final c in p.supportedColors.take(5))
                      Container(
                        width: 14,
                        height: 14,
                        margin: const EdgeInsets.only(right: 5),
                        decoration: BoxDecoration(
                          color: c.color,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.black12),
                        ),
                      ),
                    const Spacer(),
                    const Icon(
                      Icons.star_rounded,
                      size: 15,
                      color: Color(0xffffb800),
                    ),
                    const SizedBox(width: 2),
                    const Text(
                      '4.9',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${p.name} · ${p.liters} lít',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  p.tagline,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  p.description,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
                const Divider(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Giá có sẵn',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            money(p.basePrice),
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.outlined(
                      tooltip: 'Chỉnh sửa mẫu này',
                      onPressed: () => open(previewDesign),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: () => showProduct(p),
                      icon: const Icon(Icons.tune_rounded, size: 18),
                      label: const Text('Xem mẫu'),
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
      appBar: tab == 1 && editing != null
          ? null
          : AppBar(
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
                        [
                          'Balo có sẵn',
                          'Tự thiết kế',
                          'Thiết kế của tôi',
                          'PackCraft',
                          'Giỏ hàng',
                        ][tab],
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
                IconButton(
                  tooltip: 'Đổi giao diện',
                  icon: const Icon(Icons.brightness_6_outlined),
                  onPressed: widget.toggleTheme,
                ),
                if (tab == 3)
                  IconButton(
                    tooltip: shop.user == null
                        ? 'Đăng nhập'
                        : 'Đăng xuất · ${shop.user}',
                    onPressed: ready ? account : null,
                    icon: Icon(
                      shop.user == null ? Icons.person_outline : Icons.logout,
                    ),
                  ),
                if (tab == 0 && saved.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: TextButton.icon(
                      onPressed: () => setState(() => tab = 2),
                      icon: const Icon(Icons.bookmarks_outlined, size: 18),
                      label: Text('${saved.length} đã lưu'),
                    ),
                  ),
              ],
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: const [3, 0, 1, 2, 4].indexOf(tab),
        labelBehavior: MediaQuery.sizeOf(context).width < 580
            ? NavigationDestinationLabelBehavior.onlyShowSelected
            : NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (i) =>
            setState(() => tab = const [3, 0, 1, 2, 4][i]),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            label: "Trang chủ",
          ),
          const NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront),
            label: 'Cửa hàng',
          ),
          const NavigationDestination(
            icon: Icon(Icons.tune),
            label: 'Tự thiết kế',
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
          NavigationDestination(
            icon: Badge(
              isLabelVisible: shop.quantity > 0,
              label: Text('${shop.quantity}'),
              child: const Icon(Icons.shopping_bag_outlined),
            ),
            label: 'Giỏ hàng',
          ),
        ],
      ),
      body: !ready
          ? const Center(child: CircularProgressIndicator())
          : tab == 3
          ? ShopHome(open: open, browse: browse)
          : tab == 4
          ? CartPage(shop: shop, update: updateShop, browse: browse)
          : tab == 1
          ? studio()
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1220),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                  children: [
                    if (tab == 0) ...[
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
                            final columns = box.maxWidth >= 1020
                                ? 3
                                : box.maxWidth >= 650
                                ? 2
                                : 1;
                            final width =
                                (box.maxWidth - 16 * (columns - 1)) / columns;
                            return Wrap(
                              spacing: 16,
                              runSpacing: 16,
                              children: [
                                for (final p in filtered)
                                  SizedBox(width: width, child: productCard(p)),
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

class Comparison extends StatelessWidget {
  const Comparison(this.items, {super.key});
  final List<Design> items;

  Future<void> _shareComparison(
    BuildContext context,
    Design a,
    Design b,
  ) async {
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
      [
        'Kích thước',
        'Size ${a.size} (${a.liters} lít)',
        'Size ${b.size} (${b.liters} lít)',
      ],
      ['Chất liệu', a.material, b.material],
      ['Vị trí khóa', a.zipperLayout, b.zipperLayout],
      ['Màu thân', a.color, b.color],
      [
        'Ngăn trước',
        for (final d in [a, b])
          '${d.accentColor} · ${d.frontPosition} · ${(d.frontPocketScale * 100).round()}%',
      ],
      ['Túi hông phải', a.sideSummary(false), b.sideSummary(false)],
      ['Hông trái', a.sideSummary(true), b.sideSummary(true)],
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
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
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
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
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
