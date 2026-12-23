import 'showcase.dart';
import 'pack_ui.dart';
import 'shop.dart';
import 'local_backup.dart';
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
      next.backupShop();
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
        shop.backupShop();
      } catch (_) {
        storageWarning();
      }
    });
  }

  void addCart(Design design) {
    shop.add(design);
    updateShop();
    if (!shop.notices) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Đã thêm ${design.product.name} vào giỏ'),
          action: SnackBarAction(label: 'Xem giỏ', onPressed: cart),
        ),
      );
  }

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
      backupDesigns(saved, draft);
    } catch (_) {
      storageWarning();
    }
    try {
      await shop.load();
      shop.backupShop();
    } catch (_) {
      storageWarning();
    }
    if (mounted) setState(() => ready = true);
  }

  Future<void> pending = Future.value();
  void backupDesigns(List<Design> items, Design? current) {
    backup('device', 'designs', {'saved': items, 'draft': current});
  }

  void persist() {
    final savedSnapshot = saved.map((d) => d.copy()).toList();
    final draftSnapshot = draft?.copy();
    pending = pending.then((_) async {
      try {
        final ok = await storage.saveAll(
          saved: savedSnapshot,
          draft: draftSnapshot,
        );
        if (ok) {
          backupDesigns(savedSnapshot, draftSnapshot);
        } else {
          storageWarning();
        }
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

  Design displayDesign(BackpackProduct product) =>
      showcaseDesign(product, cardColors[product.id]);

  Design displayListing(StoreListing item) =>
      item.buildDesign(cardColors[item.id]);

  void showListing(StoreListing item) {
    final design = displayListing(item);
    final product = item.product;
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
                child: BagPreview(design, -.45),
              ),
              const SizedBox(height: 12),
              Text(
                item.name,
                style: Theme.of(sheet).textTheme.headlineSmall,
              ),
              Text(
                '${item.liters} lít · Màu ${design.color} · ${money(design.total)}',
              ),
              const SizedBox(height: 8),
              Text(
                'Chất liệu ${design.material} · Ngăn trước ${design.accentColor} · Quai ${design.strapColor} · Khóa ${design.zipper}',
              ),
              const SizedBox(height: 8),
              Text(item.description),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  Navigator.pop(sheet);
                  open(design);
                },
                child: const Text('Tùy chỉnh mẫu này'),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(sheet);
                  addCart(design);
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

  void showProduct(BackpackProduct product) {
    final design = displayDesign(product);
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
                child: BagPreview(design, -.45),
              ),
              const SizedBox(height: 12),
              Text(
                product.name,
                style: Theme.of(sheet).textTheme.headlineSmall,
              ),
              Text(
                '${product.liters} lít · Màu ${design.color} · ${money(design.total)}',
              ),
              const SizedBox(height: 8),
              Text(
                'Ngăn trước ${design.accentColor} · Quai ${design.strapColor} · Khóa ${design.zipper} · Lót ${design.lining}',
              ),
              const SizedBox(height: 8),
              Text(product.description),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  Navigator.pop(sheet);
                  open(design);
                },
                child: const Text('Tùy chỉnh mẫu này'),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(sheet);
                  addCart(design);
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
          const SizedBox(height: 4),
          Text(
            '${studioModels.length} mẫu balo 3D chuẩn để bạn tự phối màu, chất liệu và phụ kiện',
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
          ),
          const SizedBox(height: 12),
          for (final p in studioModels)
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
                  p.id == 'Mini' || Design(p.id).imported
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
      onCart: addCart,
      cartButton: cartButton,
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
          collectionIndex = 0;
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
      subject: d.name.isEmpty ? 'Thiết kế ${d.product.name}' : d.name,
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

  List<StoreListing> get _filteredListings {
    final q = searchQuery.trim().toLowerCase();
    final prices = {
      for (final item in storeListings) item.id: displayListing(item).total,
    };
    final results = storeListings.where((item) {
      if (likedOnly && !shop.favorites.contains(item.id)) return false;
      if (maxPrice != null && prices[item.id]! > maxPrice!) return false;
      if (minCapacity != null && item.liters < minCapacity!) return false;
      if (filterColor != null && item.swatches.first != filterColor) {
        return false;
      }
      final matchCategory =
          selectedCategory == 'Tất cả' || item.category == selectedCategory;
      final matchQuery =
          q.isEmpty ||
          item.name.toLowerCase().contains(q) ||
          item.tagline.toLowerCase().contains(q) ||
          item.description.toLowerCase().contains(q);
      return matchCategory && matchQuery;
    }).toList();
    if (sort == 'Giá tăng') {
      results.sort((a, b) => prices[a.id]!.compareTo(prices[b.id]!));
    }
    if (sort == 'Giá giảm') {
      results.sort((a, b) => prices[b.id]!.compareTo(prices[a.id]!));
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
          'Bản nháp · ${currentDraft.product.name}',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          'Màu ${currentDraft.color} · ${currentDraft.pocketSummary} · ${money(currentDraft.total)}',
        ),
        trailing: FilledButton.tonal(
          onPressed: () => open(currentDraft),
          child: const Text('Tiếp tục'),
        ),
      ),
    );
  }

  int collectionIndex = 0;
  int budget = 500000, suggestion = 0;
  final cardColors = <String, String>{};
  ColorScheme get colors => Theme.of(context).colorScheme;
  static const categories = {
    'Đi học': Icons.school_outlined,
    'Công sở': Icons.work_outline,
    'Dã ngoại': Icons.landscape_outlined,
    'Thể thao': Icons.fitness_center,
  };
  static const heading = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w800,
    letterSpacing: -.4,
  );

  void goStore([String category = 'Tất cả']) {
    search.clear();
    setState(() {
      searchQuery = '';
      maxPrice = null;
      minCapacity = null;
      filterColor = null;
      likedOnly = false;
      sort = 'Mặc định';
      selectedCategory = category;
      tab = 0;
    });
  }

  void collection(int index) => setState(() {
    tab = 2;
    collectionIndex = index;
  });
  void cart() {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, refresh) => Scaffold(
            appBar: AppBar(
              title: Text('Giỏ hàng (${shop.quantity})', style: heading),
            ),
            body: CartPage(
              shop: shop,
              update: () {
                updateShop();
                refresh(() {});
              },
              browse: () {
                Navigator.pop(ctx);
                goStore();
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget get cartButton => IconButton(
    tooltip: 'Giỏ hàng',
    onPressed: cart,
    icon: Badge(
      backgroundColor: colors.primary,
      isLabelVisible: shop.quantity > 0,
      label: Text('${shop.quantity}'),
      child: const Icon(Icons.shopping_cart_outlined),
    ),
  );

  Widget grid(List<Widget> items) => LayoutBuilder(
    builder: (ctx, b) {
      final width = (b.maxWidth - 12) / 2;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final item in items) SizedBox(width: width, child: item),
        ],
      );
    },
  );
  Widget productCard(BackpackProduct p, {bool compact = false}) {
    final liked = shop.favorites.contains(p.id);
    final d = displayDesign(p);
    final swatches = showcaseColors(p);
    return Material(
      color: colors.onSurface.withValues(alpha: .035),
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showProduct(p),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Container(
                  height: compact ? 113 : 148,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        p.previewBgColor.withValues(alpha: .42),
                        p.previewBgColor.withValues(alpha: .12),
                      ],
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(6, 8, 6, 0),
                    child: BagPreview(d, -.34),
                  ),
                ),
                Positioned(
                  right: 0,
                  top: 0,
                  child: IconButton(
                    tooltip: liked ? 'Bỏ yêu thích' : 'Yêu thích',
                    iconSize: 21,
                    icon: Icon(
                      liked ? Icons.favorite : Icons.favorite_border,
                      color: liked ? colors.primary : colors.onSurfaceVariant,
                    ),
                    onPressed: () {
                      if (!shop.favorites.add(p.id)) {
                        shop.favorites.remove(p.id);
                      }
                      updateShop();
                    },
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final name in swatches)
                      Tooltip(
                        key: ValueKey('swatch-${p.id}-$name'),
                        message: name,
                        child: InkWell(
                          onTap: () => setState(() => cardColors[p.id] = name),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Container(
                              width: 15,
                              height: 15,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: p.colorByName(name).color,
                                border: Border.all(
                                  color: colors.surface,
                                  width: 1,
                                ),
                                boxShadow: name == d.color
                                    ? [
                                        BoxShadow(
                                          color: colors.primary,
                                          spreadRadius: 1.4,
                                        ),
                                      ]
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(11, 4, 8, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${p.name} · ${p.liters} lít',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          money(d.total),
                          style: TextStyle(
                            color: colors.primary,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!compact)
                    IconButton.filledTonal(
                      tooltip: 'Thiết kế ${p.name}',
                      style: IconButton.styleFrom(
                        backgroundColor: colors.surface,
                        foregroundColor: colors.onSurface,
                        minimumSize: const Size.square(34),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 17),
                      onPressed: () => open(d),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget listingCard(StoreListing item, {bool compact = false}) {
    final p = item.product;
    final liked = shop.favorites.contains(item.id);
    final d = displayListing(item);
    final swatches = item.swatches;
    return Material(
      color: colors.onSurface.withValues(alpha: .035),
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showListing(item),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Container(
                  height: compact ? 113 : 148,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        p.previewBgColor.withValues(alpha: .42),
                        p.previewBgColor.withValues(alpha: .12),
                      ],
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(6, 8, 6, 0),
                    child: BagPreview(d, -.34),
                  ),
                ),
                Positioned(
                  right: 0,
                  top: 0,
                  child: IconButton(
                    tooltip: liked ? 'Bỏ yêu thích' : 'Yêu thích',
                    iconSize: 21,
                    icon: Icon(
                      liked ? Icons.favorite : Icons.favorite_border,
                      color: liked ? colors.primary : colors.onSurfaceVariant,
                    ),
                    onPressed: () {
                      if (!shop.favorites.add(item.id)) {
                        shop.favorites.remove(item.id);
                      }
                      updateShop();
                    },
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final name in swatches)
                      Tooltip(
                        key: ValueKey('swatch-${item.id}-$name'),
                        message: name,
                        child: InkWell(
                          onTap: () =>
                              setState(() => cardColors[item.id] = name),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Container(
                              width: 15,
                              height: 15,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: p.colorByName(name).color,
                                border: Border.all(
                                  color: colors.surface,
                                  width: 1,
                                ),
                                boxShadow: name == d.color
                                    ? [
                                        BoxShadow(
                                          color: colors.primary,
                                          spreadRadius: 1.4,
                                        ),
                                      ]
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(11, 4, 8, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${item.name} · ${item.liters} lít',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          money(d.total),
                          style: TextStyle(
                            color: colors.primary,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!compact)
                    IconButton.filledTonal(
                      tooltip: 'Thiết kế ${item.name}',
                      style: IconButton.styleFrom(
                        backgroundColor: colors.surface,
                        foregroundColor: colors.onSurface,
                        minimumSize: const Size.square(34),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 17),
                      onPressed: () => open(d),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget home() {
    final choices =
        [
            for (final p in catalogProducts)
              for (final pocket in p.supportedPockets)
                if (p.id != 'Mini' || pocket.isNone)
                  for (final charm in [false, true])
                    (displayDesign(p)
                      ..pocket = pocket.name
                      ..charm = charm),
          ]
          ..removeWhere((d) => d.total > budget)
          ..sort((a, b) => b.total.compareTo(a.total));
    // The entry-level budget may only cover a product without premium trim.
    if (choices.isEmpty) {
      choices.addAll(
        catalogProducts
            .map((p) => Design(p.id, color: cardColors[p.id]))
            .where((d) => d.total <= budget),
      );
    }
    final pick = choices[suggestion % choices.length];
    return ListView(
      key: const PageStorageKey('home'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      children: [
        Container(
          height: 196,
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            image: const DecorationImage(
              image: AssetImage('assets/poster.png'),
              fit: BoxFit.cover,
              alignment: Alignment(.04, 0),
            ),
            color: const Color(0xff173c24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Balo của bạn.\nPhong cách\ncủa bạn.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 23,
                  height: 1.12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -.65,
                  shadows: [Shadow(color: Colors.black54, blurRadius: 6)],
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () => setState(() => tab = 1),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: const StadiumBorder(),
                ),
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.arrow_forward, size: 17),
                label: const Text('Tự thiết kế 3D'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            for (final e in categories.entries)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Material(
                    color: colors.onSurface.withValues(alpha: .04),
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => goStore(e.key),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        child: Column(
                          children: [
                            Icon(e.value, size: 23),
                            const SizedBox(height: 5),
                            Text(
                              e.key,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        Row(
          children: [
            const Expanded(child: Text('Mẫu nổi bật', style: heading)),
            TextButton(
              onPressed: () => goStore(),
              child: const Text('Xem tất cả →'),
            ),
          ],
        ),
        grid([
          for (final id in ['Laptop', 'Rolltop'])
            productCard(productById(id), compact: true),
        ]),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.primary.withValues(alpha: .055),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Phối theo ngân sách',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    money(budget),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              Slider(
                min: 310000,
                max: 1000000,
                divisions: 69,
                value: budget.toDouble(),
                onChanged: (v) => setState(() {
                  budget = v.round();
                  suggestion = 0;
                }),
              ),
              Row(
                children: [
                  SizedBox.square(dimension: 62, child: BagPreview(pick, -.34)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${pick.product.name} · ${pick.color}\n${money(pick.total)}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Gợi ý khác',
                    onPressed: choices.length > 1
                        ? () => setState(() => suggestion++)
                        : null,
                    icon: const Icon(Icons.shuffle),
                  ),
                ],
              ),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => open(pick),
                  child: const Text('Chỉnh bản phối'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> filters() async {
    var price = maxPrice, capacity = minCapacity;
    var shade = filterColor;
    var liked = likedOnly;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) {
          Widget choices<T>(
            String title,
            List<T> values,
            T current,
            String Function(T) label,
            ValueChanged<T> change,
          ) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              Wrap(
                spacing: 7,
                children: [
                  for (final v in values)
                    ChoiceChip(
                      label: Text(label(v)),
                      selected: v == current,
                      showCheckmark: false,
                      onSelected: (_) => refresh(() => change(v)),
                    ),
                ],
              ),
              const SizedBox(height: 12),
            ],
          );
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(child: Text('Bộ lọc', style: heading)),
                      TextButton(
                        onPressed: () => refresh(() {
                          price = null;
                          capacity = null;
                          shade = null;
                          liked = false;
                        }),
                        child: const Text('Đặt lại'),
                      ),
                    ],
                  ),
                  choices<int?>(
                    'Giá tối đa',
                    [null, 400000, 500000, 600000],
                    price,
                    (v) => v == null ? 'Tất cả' : money(v),
                    (v) => price = v,
                  ),
                  choices<int?>(
                    'Dung tích tối thiểu',
                    [null, 18, 24, 26],
                    capacity,
                    (v) => v == null ? 'Tất cả' : '$v lít',
                    (v) => capacity = v,
                  ),
                  choices<String?>(
                    'Màu mặc định',
                    [
                      null,
                      ...{
                        for (final item in storeListings) item.swatches.first,
                      },
                    ],
                    shade,
                    (v) => v ?? 'Tất cả',
                    (v) => shade = v,
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: liked,
                    onChanged: (v) => refresh(() => liked = v!),
                    title: const Text('Chỉ hiện mẫu yêu thích'),
                  ),
                  FilledButton(
                    onPressed: () {
                      setState(() {
                        maxPrice = price;
                        minCapacity = capacity;
                        filterColor = shade;
                        likedOnly = liked;
                      });
                      Navigator.pop(ctx);
                    },
                    child: const Text('Áp dụng'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget store() {
    final items = _filteredListings;
    final active =
        maxPrice != null ||
        minCapacity != null ||
        likedOnly ||
        filterColor != null;
    return ListView(
      key: const PageStorageKey('shop'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        TextField(
          controller: search,
          onChanged: (v) => setState(() => searchQuery = v),
          decoration: InputDecoration(
            hintText: 'Tìm balo',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: searchQuery.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      search.clear();
                      setState(() => searchQuery = '');
                    },
                  ),
            filled: true,
            fillColor: colors.onSurface.withValues(alpha: .04),
            isDense: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          spacing: 5,
          children: [
            for (final cat in ['Tất cả', ...categories.keys])
              Expanded(
                flex: cat == 'Tất cả'
                    ? 8
                    : cat == 'Đi học'
                    ? 9
                    : 11,
                child: ChoiceChip(
                  showCheckmark: false,
                  labelPadding: EdgeInsets.zero,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 3,
                    vertical: 5,
                  ),
                  label: SizedBox(
                    width: double.infinity,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        cat,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          color: cat == selectedCategory
                              ? colors.onPrimary
                              : colors.onSurface,
                        ),
                      ),
                    ),
                  ),
                  backgroundColor: colors.onSurface.withValues(alpha: .04),
                  selectedColor: colors.primary,
                  side: BorderSide.none,
                  selected: selectedCategory == cat,
                  onSelected: (_) => setState(() => selectedCategory = cat),
                ),
              ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: Text(
                '${items.length} sản phẩm',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (v) => setState(() => sort = v),
              itemBuilder: (_) => [
                for (final v in ['Mặc định', 'Giá tăng', 'Giá giảm'])
                  CheckedPopupMenuItem(
                    checked: sort == v,
                    value: v,
                    child: Text(v),
                  ),
              ],
              child: Row(
                children: [
                  const Icon(Icons.swap_vert, size: 19),
                  Text(
                    sort == 'Mặc định' ? 'Sắp xếp' : sort,
                    style: const TextStyle(fontSize: 13),
                  ),
                  const Icon(Icons.expand_more, size: 18),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: filters,
              icon: const Icon(Icons.filter_alt_outlined, size: 18),
              label: Text(active ? 'Lọc •' : 'Lọc'),
              style: TextButton.styleFrom(
                foregroundColor: active ? colors.primary : colors.onSurface,
              ),
            ),
          ],
        ),
        if (items.isEmpty)
          empty('Không tìm thấy balo phù hợp', 'Xóa bộ lọc', () => goStore())
        else
          grid([for (final item in items) listingCard(item)]),
      ],
    );
  }

  Widget empty(String message, String action, VoidCallback tap) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 42),
    child: Column(
      children: [
        Icon(Icons.backpack_outlined, size: 46, color: colors.primary),
        const SizedBox(height: 12),
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        FilledButton.tonal(onPressed: tap, child: Text(action)),
      ],
    ),
  );

  Widget savedCard(Design d) {
    final checked = selected.contains(d.id);
    return Material(
      color: colors.onSurface.withValues(alpha: .035),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: checked ? colors.primary : Colors.transparent),
      ),
      child: InkWell(
        onTap: () => open(d),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                SizedBox(
                  height: 164,
                  width: double.infinity,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 20),
                    child: BagPreview(d, -.28),
                  ),
                ),
                Checkbox(
                  value: checked,
                  onChanged: !checked && selected.length == 2
                      ? null
                      : (v) => setState(() {
                          if (v!) {
                            selected.add(d.id);
                          } else {
                            selected.remove(d.id);
                          }
                        }),
                ),
                Positioned(
                  right: 0,
                  child: PopupMenuButton<String>(
                    icon: const Icon(Icons.more_horiz),
                    onSelected: (v) {
                      switch (v) {
                        case 'Chỉnh sửa':
                          open(d);
                        case 'Chia sẻ':
                          _shareDesign(d);
                        case 'Thêm vào giỏ':
                          addCart(d);
                        case 'Xóa':
                          _deleteDesign(d);
                      }
                    },
                    itemBuilder: (_) => [
                      for (final v in [
                        'Chỉnh sửa',
                        'Chia sẻ',
                        'Thêm vào giỏ',
                        'Xóa',
                      ])
                        PopupMenuItem(value: v, child: Text(v)),
                    ],
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    d.name.isEmpty ? d.product.name : d.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    money(d.total),
                    style: TextStyle(
                      color: colors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '${d.product.name} · ${d.liters}L',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget library() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PackTabs(
          const ['Đã lưu', 'Bản nháp', 'Yêu thích'],
          collectionIndex,
          collection,
        ),
        const SizedBox(height: 14),
        Expanded(
          child: ListView(
            key: ValueKey(collectionIndex),
            children: [
              if (collectionIndex == 0)
                if (saved.isEmpty)
                  empty(
                    'Bạn chưa lưu thiết kế nào',
                    'Bắt đầu thiết kế',
                    () => setState(() => tab = 1),
                  )
                else
                  grid([for (final d in saved) savedCard(d)])
              else if (collectionIndex == 1)
                if (draft == null)
                  empty(
                    'Chưa có bản nháp',
                    'Bắt đầu thiết kế',
                    () => setState(() => tab = 1),
                  )
                else ...[
                  SizedBox(height: 240, child: BagPreview(draft!, -.34)),
                  _draftBanner(draft!),
                ]
              else if (shop.favorites.isEmpty)
                empty(
                  'Bạn chưa có mẫu yêu thích',
                  'Khám phá cửa hàng',
                  () => goStore(),
                )
              else
                grid([
                  for (final item in storeListings)
                    if (shop.favorites.contains(item.id)) listingCard(item),
                ]),
            ],
          ),
        ),
        if (collectionIndex == 0 && saved.isNotEmpty)
          FilledButton.icon(
            onPressed: selected.length != 2
                ? null
                : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => Comparison(
                        saved.where((d) => selected.contains(d.id)).toList(),
                      ),
                    ),
                  ),
            icon: const Icon(Icons.compare_arrows),
            label: Text('So sánh (${selected.length}/2)'),
          ),
      ],
    ),
  );
  Future<void> editProfile({bool address = false}) async {
    var name = shop.displayName, email = shop.email, location = shop.address;
    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(address ? 'Địa chỉ giao hàng' : 'Thông tin cá nhân'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (address)
                TextFormField(
                  initialValue: location,
                  maxLines: 3,
                  maxLength: 180,
                  decoration: const InputDecoration(labelText: 'Địa chỉ'),
                  onChanged: (v) => location = v,
                )
              else ...[
                TextFormField(
                  initialValue: name,
                  maxLength: 48,
                  decoration: const InputDecoration(labelText: 'Tên hiển thị'),
                  onChanged: (v) => name = v,
                ),
                TextFormField(
                  initialValue: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email'),
                  onChanged: (v) => email = v,
                ),
              ],
              const Text(
                backupEnabled
                    ? 'Thông tin lưu trên thiết bị và sao lưu vào MySQL trên máy tính.'
                    : 'Thông tin chỉ được lưu trên thiết bị này.',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    if (save != true || !mounted) return;
    shop
      ..displayName = name.trim()
      ..email = email.trim()
      ..address = location.trim();
    updateShop();
  }

  void orders() => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Đơn hàng của tôi', style: heading)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (shop.orders.isEmpty)
              const Center(child: Text('Chưa có đơn hàng mô phỏng.')),
            for (final order in shop.orders) OrderCard(order),
          ],
        ),
      ),
    ),
  );

  Widget profile() {
    final title = shop.displayName.isNotEmpty
        ? shop.displayName
        : shop.user ?? 'Khách';
    Widget row(
      IconData icon,
      String label,
      VoidCallback tap, {
      String? detail,
    }) => ListTile(
      leading: Icon(icon, size: 22),
      title: Text(
        label,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      subtitle: detail == null || detail.isEmpty
          ? null
          : Text(detail, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: const Icon(Icons.chevron_right, size: 20),
      onTap: tap,
    );
    Widget stat(int count, String label, VoidCallback tap) => Expanded(
      child: InkWell(
        onTap: tap,
        child: Column(
          children: [
            Text(
              count.toString().padLeft(2, '0'),
              style: TextStyle(
                color: colors.primary,
                fontWeight: FontWeight.w800,
                fontSize: 21,
              ),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 37,
              backgroundColor: colors.primary.withValues(alpha: .11),
              child: Text(
                title.characters.first.toUpperCase(),
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: colors.primary,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: heading,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    shop.email.isNotEmpty
                        ? shop.email
                        : shop.user ?? 'Hồ sơ trên thiết bị',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => editProfile(),
              tooltip: 'Sửa hồ sơ',
              icon: const Icon(Icons.edit_outlined),
            ),
          ],
        ),
        Container(
          margin: const EdgeInsets.symmetric(vertical: 18),
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: colors.primary.withValues(alpha: .075),
          ),
          child: Row(
            children: [
              stat(saved.length, 'Thiết kế', () => collection(0)),
              stat(shop.favorites.length, 'Yêu thích', () => collection(2)),
              stat(shop.orders.length, 'Đơn hàng', orders),
            ],
          ),
        ),
        const Text('Hoạt động', style: heading),
        Card(
          child: Column(
            children: [
              row(Icons.receipt_long_outlined, 'Đơn hàng của tôi', orders),
              row(
                Icons.location_on_outlined,
                'Địa chỉ giao hàng',
                () => editProfile(address: true),
                detail: shop.address,
              ),
              row(
                Icons.favorite_outline,
                'Sản phẩm yêu thích',
                () => collection(2),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text('Cài đặt', style: heading),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.dark_mode_outlined),
                title: const Text('Chế độ tối'),
                value: Theme.of(context).brightness == Brightness.dark,
                onChanged: (_) => widget.toggleTheme(),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.notifications_none),
                title: const Text('Thông báo thêm vào giỏ'),
                value: shop.notices,
                onChanged: (v) {
                  shop.notices = v;
                  updateShop();
                },
              ),
              row(
                Icons.menu_book_outlined,
                'Hướng dẫn sử dụng',
                () => showDialog<void>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Thiết kế balo'),
                    content: const Text(
                      'Chọn mẫu trong Cửa hàng hoặc Thiết kế. Kéo trên balo để xoay, rồi chọn từng bộ phận để phối màu. Chuyển sang Bên trong để chọn lớp lót và ngăn túi.\n\nLưu hai thiết kế và tích chọn cả hai trong Bộ sưu tập để so sánh.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Đóng'),
                      ),
                    ],
                  ),
                ),
              ),
              row(
                shop.user == null ? Icons.login : Icons.logout,
                shop.user == null ? 'Đăng nhập' : 'Đăng xuất · ${shop.user}',
                account,
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final designing = tab == 1 && editing != null;
    return Scaffold(
      appBar: designing
          ? null
          : AppBar(
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: colors.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.backpack_rounded,
                      size: 19,
                      color: colors.onPrimary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    [
                      'Cửa hàng',
                      'Chọn mẫu balo',
                      'Bộ sưu tập',
                      'PackCraft',
                      'Cá nhân',
                    ][tab],
                    style: heading,
                  ),
                ],
              ),
              actions: [if (ready) cartButton, const SizedBox(width: 6)],
            ),
      bottomNavigationBar: PackNavigation(tab, (v) => setState(() => tab = v)),
      body: !ready
          ? const Center(child: CircularProgressIndicator())
          : tab == 1
          ? studio()
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: KeyedSubtree(
                  key: ValueKey(tab),
                  child: switch (tab) {
                    0 => store(),
                    2 => library(),
                    4 => profile(),
                    _ => home(),
                  },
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
      ['Mẫu', a.product.name, b.product.name],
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
      [
        'Túi hông phải',
        a.mini ? a.pocketSummary : a.sideSummary(false),
        b.mini ? b.pocketSummary : b.sideSummary(false),
      ],
      if (!a.mini || !b.mini)
        ['Hông trái', a.sideSummary(true), b.sideSummary(true)],
      ['Ngăn trong', a.interiorSummary, b.interiorSummary],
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
                            '${item.product.name} · ${money(item.total)}',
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
