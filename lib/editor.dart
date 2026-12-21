import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'compatibility.dart';
import 'design.dart';
import 'preview.dart';
import 'share_helper.dart';

class Designer extends StatefulWidget {
  const Designer(
    this.design, {
    required this.onDraft,
    required this.onSave,
    required this.onChooseModel,
    this.onSwitchModel,
    super.key,
  });
  final VoidCallback onChooseModel;
  final ValueChanged<String>? onSwitchModel;
  final Design design;
  final ValueChanged<Design> onDraft, onSave;
  @override
  State<Designer> createState() => _DesignerState();
}

class _DesignerState extends State<Designer> {
  Design get d => widget.design;
  double angle = -.42;
  String activePartLabel = 'Thân cặp';
  CompatibilityConflict? pendingConflict;

  final undoStack = <Design>[];
  final redoStack = <Design>[];

  void restore(List<Design> from, List<Design> to) {
    final previous = from.removeLast();
    to.add(d.copy());
    setState(() {
      d.color = previous.color;
      d.pocket = previous.pocket;
      d.charm = previous.charm;
      pendingConflict = null;
      activePartLabel = 'Thân cặp';
    });
    widget.onDraft(d);
  }

  String get _viewAngleLabel {
    final normalized = ((angle % (2 * math.pi)) + 2 * math.pi) % (2 * math.pi);
    if (normalized < 0.35 || normalized > 2 * math.pi - 0.35) {
      return 'Mặt trước';
    }
    if (normalized > 4.2 && normalized < 5.3) {
      return 'Hông phải';
    }
    if (normalized > 2.4 && normalized < 3.9) {
      return 'Mặt sau';
    }
    return 'Góc 3/4';
  }

  String get _activePartDetail {
    switch (activePartLabel) {
      case 'Hông phải':
        return 'Hông phải · ${d.pocket}';
      case 'Mặt trước':
        return 'Mặt trước · ${d.accessorySummary}';
      default:
        return 'Thân cặp · Màu ${d.color}';
    }
  }

  void change(VoidCallback update, {String? focusPart}) {
    final before = d.copy();
    setState(() {
      update();
      if (before.color != d.color ||
          before.pocket != d.pocket ||
          before.charm != d.charm) {
        undoStack.add(before);
        if (undoStack.length > 40) undoStack.removeAt(0);
        redoStack.clear();
      }
      if (focusPart != null) activePartLabel = focusPart;
    });
    widget.onDraft(d);
  }

  Future<void> pocket(String next) async {
    final conflict = checkPocketConflict(d, next);
    if (conflict != null) {
      setState(() {
        pendingConflict = conflict;
        activePartLabel = 'Hông phải';
        angle = -1.57;
      });
      final replace = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(conflict.title),
          content: Text(conflict.message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Giữ túi cũ'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Thay túi'),
            ),
          ],
        ),
      );
      if (replace != true || !mounted) return;
      change(() {
        d.pocket = next;
        pendingConflict = null;
      }, focusPart: 'Hông phải');
      return;
    }

    change(() {
      d.pocket = next;
      pendingConflict = null;
    }, focusPart: 'Hông phải');
  }

  void _resolveBannerConflict() {
    final conflict = pendingConflict;
    if (conflict == null) return;
    change(() {
      d.pocket = conflict.requestedOption;
      pendingConflict = null;
    }, focusPart: 'Hông phải');
  }

  Future<void> _shareCurrent() async {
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

  Future<void> save() async {
    var name = d.name.isEmpty ? d.model : d.name;
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => AlertDialog(
          title: const Text('Lưu thiết kế'),
          content: TextFormField(
            initialValue: name,
            autofocus: true,
            maxLength: 48,
            decoration: const InputDecoration(labelText: 'Tên thiết kế'),
            onChanged: (v) => refresh(() => name = v),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: name.trim().isEmpty
                  ? null
                  : () => Navigator.pop(ctx, name.trim()),
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
    if (result == null || !mounted) return;
    d.name = result;
    if (d.id.isEmpty) d.id = DateTime.now().microsecondsSinceEpoch.toString();
    widget.onSave(d);
  }

  Widget _sectionCard({required String title, required Widget child}) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final product = d.product;
    final breakdown = calculatePrice(d);
    final selectedPocket = product.pocketByName(d.pocket);
    final charmAccessory = product.accessoryById('charm');
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: "Chọn dáng cặp",
          icon: const Icon(Icons.arrow_back),
          onPressed: widget.onChooseModel,
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Thiết kế ${d.model}',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
            Text(
              '${product.tagline} · ${d.liters} lít',
              style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Hoàn tác',
            icon: const Icon(Icons.undo),
            onPressed: undoStack.isEmpty
                ? null
                : () => restore(undoStack, redoStack),
          ),
          IconButton(
            tooltip: 'Làm lại',
            icon: const Icon(Icons.redo),
            onPressed: redoStack.isEmpty
                ? null
                : () => restore(redoStack, undoStack),
          ),
          IconButton(
            tooltip: 'Chia sẻ thiết kế',
            icon: const Icon(Icons.share_outlined),
            onPressed: _shareCurrent,
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tổng cộng',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                    Text(
                      money(breakdown.totalPrice),
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: save,
                icon: const Icon(Icons.bookmark_outline),
                label: const Text('Lưu thiết kế'),
              ),
            ],
          ),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 860 && box.maxHeight >= 460;
          final stageHeight = wide
              ? (box.maxHeight - 105).clamp(260.0, 550.0)
              : 260.0;
          final stage = Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: stageHeight,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      product.previewBgColor,
                      product.previewBgColor.withValues(alpha: 0.5),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: scheme.outlineVariant.withValues(alpha: 0.7),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: GestureDetector(
                        onHorizontalDragUpdate: (e) =>
                            setState(() => angle += e.delta.dx * .018),
                        child: BagPreview(d, angle),
                      ),
                    ),
                    Positioned(
                      top: 12,
                      left: 12,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.label_important_outline_rounded,
                                size: 15,
                                color: scheme.primary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _activePartDetail,
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 12,
                      right: 12,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.58),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          child: Text(
                            _viewAngleLabel,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  children: [
                    IconButton(
                      tooltip: 'Xem toàn màn hình',
                      icon: const Icon(Icons.fullscreen),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => _Showroom(d.copy(), angle),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() => angle = 0),
                      child: const Text('Mặt trước'),
                    ),
                    TextButton(
                      onPressed: () => setState(() => angle = -.42),
                      child: const Text('Góc 3/4'),
                    ),
                    TextButton(
                      onPressed: () => setState(() => angle = -1.57),
                      child: const Text('Hông phải'),
                    ),
                  ],
                ),
              ),
            ],
          );
          final controls = <Widget>[
            if (widget.onSwitchModel != null)
              _sectionCard(
                title: 'Chọn dáng balo (Model)',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final p in catalogProducts)
                      ChoiceChip(
                        label: Text('${p.name} · ${p.liters}L'),
                        selected: d.model == p.id,
                        onSelected: (selected) {
                          if (selected && d.model != p.id) {
                            widget.onSwitchModel!(p.id);
                          }
                        },
                      ),
                  ],
                ),
              ),
            _sectionCard(
              title: 'Phối nhanh',
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final preset in const [
                    ('Tối giản', 'Cát', 'Không gắn', false),
                    ('Đi học', 'Navy', 'Túi khóa kéo', true),
                    ('Cuối tuần', 'Rêu', 'Túi bình nước', false),
                  ])
                    ActionChip(
                      label: Text(preset.$1),
                      onPressed: () => change(() {
                        d.color = preset.$2;
                        d.pocket = preset.$3;
                        d.charm = preset.$4;
                        pendingConflict = null;
                      }, focusPart: 'Thân cặp'),
                    ),
                ],
              ),
            ),
            if (pendingConflict != null)
              Card(
                color: const Color(0xfffff3e0),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: Color(0xffef6c00)),
                ),
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            color: Color(0xffe65100),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              pendingConflict!.title,
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(
                                    color: const Color(0xffe65100),
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(pendingConflict!.message),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [
                          FilledButton(
                            onPressed: _resolveBannerConflict,
                            child: const Text('Thay túi hiện tại'),
                          ),
                          TextButton(
                            onPressed: () =>
                                setState(() => pendingConflict = null),
                            child: const Text('Đóng cảnh báo'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              )
            else
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xffedf4f0),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.verified_outlined,
                      size: 18,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Cấu hình hợp lệ · Không có xung đột vị trí gắn',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            _sectionCard(
              title: 'Màu thân cặp',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in product.supportedColors)
                    ChoiceChip(
                      avatar: CircleAvatar(backgroundColor: c.color),
                      label: Text(c.name),
                      selected: d.color == c.name,
                      onSelected: (_) =>
                          change(() => d.color = c.name, focusPart: 'Thân cặp'),
                    ),
                ],
              ),
            ),
            _sectionCard(
              title: 'Túi hông phải',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final p in product.supportedPockets)
                        ChoiceChip(
                          label: Text(p.name),
                          selected: d.pocket == p.name,
                          onSelected: (_) => pocket(p.name),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    selectedPocket.isNone
                        ? selectedPocket.description
                        : '${selectedPocket.description} (+${money(selectedPocket.surcharge)})',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            if (charmAccessory != null)
              _sectionCard(
                title: 'Phụ kiện trang trí',
                child: CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${charmAccessory.name} (${charmAccessory.slot.label})',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${charmAccessory.description} · +${money(charmAccessory.surcharge)}',
                  ),
                  value: d.charm,
                  onChanged: (v) =>
                      change(() => d.charm = v!, focusPart: 'Mặt trước'),
                ),
              ),
            Card(
              margin: const EdgeInsets.only(bottom: 16),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Chi tiết báo giá',
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    for (final line in breakdown.allLines)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          line.slotLabel == null
                              ? line.label
                              : '${line.label} (${line.slotLabel})',
                        ),
                        trailing: Text(money(line.amount)),
                      ),
                  ],
                ),
              ),
            ),
          ];
          if (!wide) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [stage, ...controls],
            );
          }
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1280),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: SingleChildScrollView(child: stage),
                    ),
                    const SizedBox(width: 24),
                    Expanded(flex: 5, child: ListView(children: controls)),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Showroom extends StatefulWidget {
  const _Showroom(this.design, this.initialAngle);
  final Design design;
  final double initialAngle;
  @override
  State<_Showroom> createState() => _ShowroomState();
}

class _ShowroomState extends State<_Showroom>
    with SingleTickerProviderStateMixin {
  late double angle = widget.initialAngle;
  double zoom = 1;
  late final spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );
  void stop() {
    angle += spin.value * 2 * math.pi;
    spin.stop();
    spin.value = 0;
  }

  @override
  void dispose() {
    spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('${widget.design.model} · 360°')),
    body: ColoredBox(
      color: widget.design.product.previewBgColor,
      child: Column(
        children: [
          Expanded(
            child: ClipRect(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: (_) => setState(stop),
                onHorizontalDragUpdate: (e) =>
                    setState(() => angle += e.delta.dx * .014),
                child: AnimatedBuilder(
                  animation: spin,
                  builder: (_, _) => Transform.scale(
                    scale: zoom,
                    child: BagPreview(
                      widget.design,
                      angle + spin.value * 2 * math.pi,
                    ),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Thu nhỏ',
                  onPressed: zoom <= .75
                      ? null
                      : () =>
                            setState(() => zoom = (zoom - .25).clamp(.75, 2.0)),
                  icon: const Icon(Icons.remove),
                ),
                Text('${(zoom * 100).round()}%'),
                IconButton(
                  tooltip: 'Phóng to',
                  onPressed: zoom >= 2
                      ? null
                      : () =>
                            setState(() => zoom = (zoom + .25).clamp(.75, 2.0)),
                  icon: const Icon(Icons.add),
                ),
                TextButton.icon(
                  icon: Icon(spin.isAnimating ? Icons.pause : Icons.play_arrow),
                  label: Text(spin.isAnimating ? 'Dừng xoay' : 'Tự xoay'),
                  onPressed: () => setState(() {
                    if (spin.isAnimating) {
                      stop();
                    } else {
                      spin.repeat();
                    }
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
