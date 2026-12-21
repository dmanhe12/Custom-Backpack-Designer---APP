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
  double pitch = 0.0;
  String activePartLabel = 'Thân cặp';
  CompatibilityConflict? pendingConflict;
  late final TextEditingController _monogramCtrl;

  final undoStack = <Design>[];
  final redoStack = <Design>[];

  @override
  void initState() {
    super.initState();
    _monogramCtrl = TextEditingController(text: d.monogram);
  }

  @override
  void dispose() {
    _monogramCtrl.dispose();
    super.dispose();
  }

  void _applySnapshot(Design src) {
    d.size = src.size;
    d.sizeScale = src.sizeScale;
    d.frontPocketScale = src.frontPocketScale;
    d.sidePocketScale = src.sidePocketScale;
    d.strapWidthScale = src.strapWidthScale;
    d.color = src.color;
    d.accentColor = src.accentColor;
    d.strapColor = src.strapColor;
    d.zipper = src.zipper;
    d.zipperLayout = src.zipperLayout;
    d.material = src.material;
    d.pocket = src.pocket;
    d.leftPocket = src.leftPocket;
    d.charm = src.charm;
    d.reflective = src.reflective;
    d.chestStrap = src.chestStrap;
    d.backZip = src.backZip;
    d.monogram = src.monogram;
    if (_monogramCtrl.text != d.monogram) {
      _monogramCtrl.text = d.monogram;
    }
  }

  void restore(List<Design> from, List<Design> to) {
    final previous = from.removeLast();
    to.add(d.copy());
    setState(() {
      _applySnapshot(previous);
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
    if (normalized > 1.0 && normalized < 2.2) {
      return 'Hông trái';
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
      case 'Hông trái':
        return 'Hông trái · ${d.leftPocket}';
      case 'Mặt trước':
        return 'Mặt trước · ${d.accentColor == 'Đồng bộ' ? d.accessorySummary : 'Ngăn ${d.accentColor}'}';
      case 'Mặt sau':
        return 'Mặt sau · Quai ${d.strapColor}${d.chestStrap ? ' + Đai ngực' : ''}';
      case 'Chất liệu':
        return 'Chất liệu · ${d.material}';
      case 'Kích thước':
        return 'Kích thước ${d.size} (${(d.effectiveScale * 100).round()}%) · ${d.liters} lít';
      case 'Khóa kéo':
        return 'Khóa kéo · ${d.zipperLayout} (${d.zipper})';
      case 'Thêu tên':
        return d.monogram.trim().isEmpty
            ? 'Tag tên · Chưa thêu'
            : 'Tag tên · "${d.monogram.trim().toUpperCase()}"';
      default:
        return 'Thân cặp · Màu ${d.color}';
    }
  }

  void _focusCamera(double targetAngle, {double targetPitch = 0.0}) {
    angle = targetAngle;
    pitch = targetPitch;
  }

  void change(
    VoidCallback update, {
    String? focusPart,
    double? targetAngle,
    double? targetPitch,
  }) {
    final before = d.copy();
    setState(() {
      update();
      if (!before.sameConfig(d)) {
        undoStack.add(before);
        if (undoStack.length > 40) undoStack.removeAt(0);
        redoStack.clear();
      }
      if (focusPart != null) activePartLabel = focusPart;
      if (targetAngle != null) {
        _focusCamera(targetAngle, targetPitch: targetPitch ?? 0.0);
      }
    });
    widget.onDraft(d);
  }

  Future<void> pocket(String next) async {
    final conflict = checkPocketConflict(d, next);
    if (conflict != null) {
      setState(() {
        pendingConflict = conflict;
        activePartLabel = 'Hông phải';
        _focusCamera(-1.57);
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
      change(
        () {
          d.pocket = next;
          pendingConflict = null;
        },
        focusPart: 'Hông phải',
        targetAngle: -1.57,
      );
      return;
    }

    change(
      () {
        d.pocket = next;
        pendingConflict = null;
      },
      focusPart: 'Hông phải',
      targetAngle: -1.57,
    );
  }

  Future<void> leftPocketSelect(String next) async {
    final conflict = checkLeftPocketConflict(d, next);
    if (conflict != null) {
      setState(() {
        pendingConflict = conflict;
        activePartLabel = 'Hông trái';
        _focusCamera(1.57);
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
      change(
        () {
          d.leftPocket = next;
          pendingConflict = null;
        },
        focusPart: 'Hông trái',
        targetAngle: 1.57,
      );
      return;
    }

    change(
      () {
        d.leftPocket = next;
        pendingConflict = null;
      },
      focusPart: 'Hông trái',
      targetAngle: 1.57,
    );
  }

  void _resolveBannerConflict() {
    final conflict = pendingConflict;
    if (conflict == null) return;
    if (conflict.slot == AttachSlot.leftSide) {
      change(
        () {
          d.leftPocket = conflict.requestedOption;
          pendingConflict = null;
        },
        focusPart: 'Hông trái',
        targetAngle: 1.57,
      );
    } else {
      change(
        () {
          d.pocket = conflict.requestedOption;
          pendingConflict = null;
        },
        focusPart: 'Hông phải',
        targetAngle: -1.57,
      );
    }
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
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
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
    final selectedLeftPocket = product.leftPocketByName(d.leftPocket);
    final selectedMaterial = materialByName(d.material);
    final charmAccessory = product.accessoryById('charm');
    final reflectiveAccessory = product.accessoryById('reflective');
    final chestStrapAccessory = product.accessoryById('chestStrap');
    final backZipAccessory = product.accessoryById('backZip');
    final selectedZipLayout = zipperLayoutByName(d.zipperLayout);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Chọn dáng cặp',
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
              '${product.tagline} · Size ${d.size} (${d.liters} lít) · ${d.material}',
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
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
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
              : 270.0;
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
                        behavior: HitTestBehavior.opaque,
                        onPanUpdate: (e) => setState(() {
                          angle += e.delta.dx * .018;
                          pitch = (pitch + e.delta.dy * .01).clamp(-0.55, 0.55);
                        }),
                        child: BagPreview(d, angle, pitch: pitch),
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
                    Positioned(
                      bottom: 10,
                      left: 12,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.38),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          child: Text(
                            'Kéo ngang / dọc để xoay 3D',
                            style: TextStyle(color: Colors.white, fontSize: 11),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 2,
                  children: [
                    IconButton(
                      tooltip: 'Xem toàn màn hình',
                      icon: const Icon(Icons.fullscreen),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              _Showroom(d.copy(), angle, initialPitch: pitch),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _focusCamera(0)),
                      child: const Text('Mặt trước'),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _focusCamera(-.42)),
                      child: const Text('Góc 3/4'),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _focusCamera(-1.57)),
                      child: const Text('Hông phải'),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _focusCamera(1.57)),
                      child: const Text('Hông trái'),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _focusCamera(math.pi)),
                      child: const Text('Mặt sau'),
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
                    ('Tối giản', 'Cát', 'Đồng bộ', 'Canvas', 'Không gắn', false),
                    ('Đi học', 'Navy', 'Đồng bộ', 'Canvas', 'Túi khóa kéo', true),
                    (
                      'Cuối tuần',
                      'Rêu',
                      'Đồng bộ',
                      'Canvas',
                      'Túi bình nước',
                      false,
                    ),
                  ])
                    ActionChip(
                      label: Text(preset.$1),
                      onPressed: () => change(
                        () {
                          d.color = preset.$2;
                          d.accentColor = preset.$3;
                          d.strapColor = 'Đồng bộ';
                          d.zipper = 'Vàng đồng';
                          d.material = preset.$4;
                          d.pocket = preset.$5;
                          d.leftPocket = 'Không gắn';
                          d.charm = preset.$6;
                          d.reflective = false;
                          d.chestStrap = false;
                          pendingConflict = null;
                        },
                        focusPart: 'Thân cặp',
                        targetAngle: -.42,
                      ),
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
                      onSelected: (_) => change(
                        () => d.color = c.name,
                        focusPart: 'Thân cặp',
                        targetAngle: -.42,
                      ),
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
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            _sectionCard(
              title: 'Túi & cổng hông trái',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final p in defaultLeftPockets)
                        ChoiceChip(
                          label: Text(p.name),
                          selected: d.leftPocket == p.name,
                          onSelected: (_) => leftPocketSelect(p.name),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    selectedLeftPocket.isNone
                        ? selectedLeftPocket.description
                        : '${selectedLeftPocket.description} (+${money(selectedLeftPocket.surcharge)})',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            _sectionCard(
              title: 'Kích thước balo (S / M / L hoặc kéo chỉnh tỉ lệ)',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in defaultSizes)
                        ChoiceChip(
                          label: Text(
                            s.surcharge == 0
                                ? s.label
                                : '${s.label} (${s.surcharge > 0 ? '+' : ''}${s.surcharge ~/ 1000}k)',
                          ),
                          selected: d.size == s.name,
                          onSelected: (_) => change(() {
                            d.size = s.name;
                            d.sizeScale = s.scale;
                          }, focusPart: 'Kích thước'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Text('Nhỏ', style: TextStyle(fontSize: 12)),
                      Expanded(
                        child: Slider(
                          value: d.effectiveScale,
                          min: 0.80,
                          max: 1.20,
                          divisions: 16,
                          label: '${(d.effectiveScale * 100).round()}%',
                          onChanged: (val) => change(() {
                            d.sizeScale = val;
                            if ((val - 0.88).abs() < 0.01) {
                              d.size = 'S';
                            } else if ((val - 1.0).abs() < 0.01) {
                              d.size = 'M';
                            } else if ((val - 1.13).abs() < 0.01) {
                              d.size = 'L';
                            } else {
                              d.size = 'Tùy chỉnh';
                            }
                          }, focusPart: 'Kích thước'),
                        ),
                      ),
                      const Text('Lớn', style: TextStyle(fontSize: 12)),
                    ],
                  ),
                  Text(
                    'Tỉ lệ tổng thể: ${(d.effectiveScale * 100).round()}% · Dung tích ~${d.liters} lít',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Kích thước từng bộ phận',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      TextButton(
                        onPressed: () => change(() {
                          d.size = 'M';
                          d.sizeScale = 1.0;
                          d.frontPocketScale = 1.0;
                          d.sidePocketScale = 1.0;
                          d.strapWidthScale = 1.0;
                        }, focusPart: 'Kích thước'),
                        child: const Text('Đặt lại 100%'),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      SizedBox(
                        width: 96,
                        child: Text(
                          'Ngăn trước (${(d.frontPocketScale * 100).round()}%)',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      Expanded(
                        child: Slider(
                          value: d.frontPocketScale.clamp(0.75, 1.25),
                          min: 0.75,
                          max: 1.25,
                          divisions: 10,
                          onChanged: (val) => change(
                            () => d.frontPocketScale = val,
                            focusPart: 'Mặt trước',
                            targetAngle: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      SizedBox(
                        width: 96,
                        child: Text(
                          'Túi hông (${(d.sidePocketScale * 100).round()}%)',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      Expanded(
                        child: Slider(
                          value: d.sidePocketScale.clamp(0.75, 1.30),
                          min: 0.75,
                          max: 1.30,
                          divisions: 11,
                          onChanged: (val) => change(
                            () => d.sidePocketScale = val,
                            focusPart: 'Hông phải',
                            targetAngle: d.pocket != 'Không gắn' ? -1.57 : 1.57,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      SizedBox(
                        width: 96,
                        child: Text(
                          'Bản quai (${(d.strapWidthScale * 100).round()}%)',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      Expanded(
                        child: Slider(
                          value: d.strapWidthScale.clamp(0.75, 1.30),
                          min: 0.75,
                          max: 1.30,
                          divisions: 11,
                          onChanged: (val) => change(
                            () => d.strapWidthScale = val,
                            focusPart: 'Mặt sau',
                            targetAngle: math.pi,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            _sectionCard(
              title: 'Vị trí & số lượng khóa kéo',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final z in defaultZipperLayouts)
                        ChoiceChip(
                          label: Text(
                            z.surcharge == 0
                                ? z.name
                                : '${z.name} (+${z.surcharge ~/ 1000}k)',
                          ),
                          selected: d.zipperLayout == z.name,
                          onSelected: (_) => change(
                            () => d.zipperLayout = z.name,
                            focusPart: 'Khóa kéo',
                            targetAngle: 0,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    selectedZipLayout.description,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            _sectionCard(
              title: 'Phối màu từng bộ phận',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ngăn phụ mặt trước (+20.000 đ khi phối khác màu)',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final c in defaultAccentColors)
                        ChoiceChip(
                          avatar: c.name == 'Đồng bộ'
                              ? const Icon(Icons.auto_awesome, size: 15)
                              : CircleAvatar(backgroundColor: c.color),
                          label: Text(c.name),
                          selected: d.accentColor == c.name,
                          onSelected: (_) => change(
                            () => d.accentColor = c.name,
                            focusPart: 'Mặt trước',
                            targetAngle: 0,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Quai đeo & tay xách (tự quay ra mặt sau)',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final c in defaultStrapColors)
                        ChoiceChip(
                          avatar: c.name == 'Đồng bộ'
                              ? const Icon(Icons.auto_awesome, size: 15)
                              : CircleAvatar(backgroundColor: c.color),
                          label: Text(
                            c.surcharge == 0
                                ? c.name
                                : '${c.name} (+${c.surcharge ~/ 1000}k)',
                          ),
                          selected: d.strapColor == c.name,
                          onSelected: (_) => change(
                            () => d.strapColor = c.name,
                            focusPart: 'Mặt sau',
                            targetAngle: math.pi,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Khóa kéo & chi tiết kim loại',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final z in defaultZippers)
                        ChoiceChip(
                          avatar: CircleAvatar(backgroundColor: z.color),
                          label: Text(
                            z.surcharge == 0
                                ? z.name
                                : '${z.name} (+${z.surcharge ~/ 1000}k)',
                          ),
                          selected: d.zipper == z.name,
                          onSelected: (_) => change(
                            () => d.zipper = z.name,
                            focusPart: 'Mặt trước',
                            targetAngle: 0,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            _sectionCard(
              title: 'Chất liệu bề mặt',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final m in defaultMaterials)
                        ChoiceChip(
                          label: Text(
                            m.surcharge == 0
                                ? m.name
                                : '${m.name} (+${m.surcharge ~/ 1000}k)',
                          ),
                          selected: d.material == m.name,
                          onSelected: (_) => change(
                            () => d.material = m.name,
                            focusPart: 'Chất liệu',
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    selectedMaterial.description,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            _sectionCard(
              title: 'Phụ kiện & Cá nhân hóa',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _monogramCtrl,
                    maxLength: 6,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      labelText: 'Thêu tên / Ký tự lên tag mặt trước (+30.000 đ)',
                      hintText: 'VD: MANH, PC26',
                      prefixIcon: const Icon(Icons.badge_outlined),
                      suffixIcon: _monogramCtrl.text.isNotEmpty
                          ? IconButton(
                              tooltip: 'Xóa chữ thêu',
                              icon: const Icon(Icons.close),
                              onPressed: () {
                                _monogramCtrl.clear();
                                change(
                                  () => d.monogram = '',
                                  focusPart: 'Thêu tên',
                                  targetAngle: 0,
                                );
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onChanged: (v) => change(
                      () => d.monogram = v.trim(),
                      focusPart: 'Thêu tên',
                      targetAngle: 0,
                    ),
                  ),
                  if (charmAccessory != null)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '${charmAccessory.name} (${charmAccessory.slot.label})',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${charmAccessory.description} · +${money(charmAccessory.surcharge)}',
                      ),
                      value: d.charm,
                      onChanged: (v) => change(
                        () => d.charm = v!,
                        focusPart: 'Mặt trước',
                        targetAngle: 0,
                      ),
                    ),
                  if (reflectiveAccessory != null)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '${reflectiveAccessory.name} (${reflectiveAccessory.slot.label})',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${reflectiveAccessory.description} · +${money(reflectiveAccessory.surcharge)}',
                      ),
                      value: d.reflective,
                      onChanged: (v) => change(
                        () => d.reflective = v!,
                        focusPart: 'Mặt trước',
                        targetAngle: 0,
                      ),
                    ),
                  if (chestStrapAccessory != null)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '${chestStrapAccessory.name} (${chestStrapAccessory.slot.label})',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${chestStrapAccessory.description} · +${money(chestStrapAccessory.surcharge)}',
                      ),
                      value: d.chestStrap,
                      onChanged: (v) => change(
                        () => d.chestStrap = v!,
                        focusPart: 'Mặt sau',
                        targetAngle: math.pi,
                      ),
                    ),
                  if (backZipAccessory != null)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '${backZipAccessory.name} (${backZipAccessory.slot.label})',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${backZipAccessory.description} · +${money(backZipAccessory.surcharge)}',
                      ),
                      value: d.backZip,
                      onChanged: (v) => change(
                        () => d.backZip = v!,
                        focusPart: 'Mặt sau',
                        targetAngle: math.pi,
                      ),
                    ),
                ],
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
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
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
  const _Showroom(this.design, this.initialAngle, {this.initialPitch = 0});
  final Design design;
  final double initialAngle;
  final double initialPitch;
  @override
  State<_Showroom> createState() => _ShowroomState();
}

class _ShowroomState extends State<_Showroom>
    with SingleTickerProviderStateMixin {
  late double angle = widget.initialAngle;
  late double pitch = widget.initialPitch;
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
                onPanStart: (_) => setState(stop),
                onPanUpdate: (e) => setState(() {
                  angle += e.delta.dx * .014;
                  pitch = (pitch + e.delta.dy * .009).clamp(-0.55, 0.55);
                }),
                child: AnimatedBuilder(
                  animation: spin,
                  builder: (_, _) => Transform.scale(
                    scale: zoom,
                    child: BagPreview(
                      widget.design,
                      angle + spin.value * 2 * math.pi,
                      pitch: pitch,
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
                  onPressed: () => setState(() {
                    if (spin.isAnimating) {
                      stop();
                    } else {
                      spin.repeat();
                    }
                  }),
                  icon: Icon(spin.isAnimating ? Icons.pause : Icons.play_arrow),
                  label: Text(spin.isAnimating ? 'Dừng xoay' : 'Tự xoay'),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
