import 'interior.dart';
import 'part_menu.dart';

import 'dart:convert';
import 'dart:ui' as ui;

import 'download_native.dart' if (dart.library.js_interop) 'download_web.dart';

import 'package:share_plus/share_plus.dart';

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'compatibility.dart';
import 'design.dart';
import 'laptop_preview.dart';
import 'preview.dart' show BagPreview;
import 'studio_preview.dart';
import 'share_helper.dart';

class Designer extends StatefulWidget {
  const Designer(
    this.design, {
    required this.onDraft,
    required this.onSave,
    required this.onCart,
    required this.onChooseModel,
    this.cartButton,
    super.key,
  });
  final Widget? cartButton;
  final VoidCallback onChooseModel;
  final Design design;
  final ValueChanged<Design> onDraft, onSave, onCart;
  @override
  State<Designer> createState() => _DesignerState();
}

enum _DragTarget { rightPocket, leftPocket, charm }

class _DesignerState extends State<Designer> {
  final _studios = <String, GlobalKey<StudioSurfaceState>>{};
  bool inside = false;
  Design get d => widget.design;
  int section = 0;
  double angle = -.42;
  double pitch = 0.0;
  double stageZoom = 1.0;
  String activePartLabel = 'Thân cặp';
  CompatibilityConflict? pendingConflict;
  _DragTarget? dragTarget;
  bool dragOutOfBounds = false;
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
    d.lining = src.lining;
    d.innerZip = src.innerZip;
    d.sleeve = src.sleeve;
    d.casePosition = src.casePosition;
    d.frontPosition = src.frontPosition;
    d.frontPocketScale = src.frontPocketScale;
    d.frontPocket = src.frontPocket;
    d.leftTint = src.leftTint;
    d.rightTint = src.rightTint;
    d.leftPocketScale = src.leftPocketScale;
    d.rightPocketScale = src.rightPocketScale;
    d.sidePocketScale = src.sidePocketScale;
    d.strapWidthScale = src.strapWidthScale;
    d.color = src.color;
    d.accentColor = src.accentColor;
    d.strapColor = src.strapColor;
    d.zipper = src.zipper;
    d.zipperLayout = src.zipperLayout;
    d.material = src.material;
    d.pocket = src.pocket;
    d.pocketPos = src.pocketPos;
    d.leftPocket = src.leftPocket;
    d.leftPocketPos = src.leftPocketPos;
    d.swapSides = src.swapSides;
    d.charm = src.charm;
    d.interior = src.interior;
    d.charmId = src.charmId;
    d.charmPos = src.charmPos;
    d.waterBottle = src.waterBottle;
    d.rainCover = src.rainCover;
    d.reflective = src.reflective;
    d.chestStrap = src.chestStrap;
    d.backZip = src.backZip;
    d.sticker = src.sticker;
    d.monogram = src.monogram;
    d.monogramColor = src.monogramColor;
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
        return d.mini ? d.pocketSummary : 'Hông phải · ${d.pocket}';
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
        if (d.schoolAsset != null && !d.frontPocket) {
          return 'Khóa kéo gốc · ${d.zipper}';
        }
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

  void _startDragMode(_DragTarget target) {
    setState(() {
      dragTarget = target;
      dragOutOfBounds = false;
      switch (target) {
        case _DragTarget.rightPocket:
          activePartLabel = d.swapSides ? 'Hông trái' : 'Hông phải';
          _focusCamera(d.swapSides ? 1.57 : -1.57);
        case _DragTarget.leftPocket:
          activePartLabel = d.swapSides ? 'Hông phải' : 'Hông trái';
          _focusCamera(d.swapSides ? -1.57 : 1.57);
        case _DragTarget.charm:
          activePartLabel = 'Mặt trước';
          _focusCamera(0);
      }
    });
  }

  List<({String id, Offset normPos})> _validZonesFor(_DragTarget target) {
    if (target == _DragTarget.charm) {
      return const [
        (id: 'Trái', normPos: Offset(0.36, 0.64)),
        (id: 'Phải', normPos: Offset(0.64, 0.64)),
        (id: 'Đỉnh', normPos: Offset(0.42, 0.24)),
      ];
    }
    return const [
      (id: 'Trên', normPos: Offset(0.50, 0.40)),
      (id: 'Giữa', normPos: Offset(0.50, 0.56)),
      (id: 'Dưới', normPos: Offset(0.50, 0.72)),
    ];
  }

  String _currentZoneFor(_DragTarget target) => switch (target) {
    _DragTarget.rightPocket => d.pocketPos,
    _DragTarget.leftPocket => d.leftPocketPos,
    _DragTarget.charm => d.charmPos,
  };

  void _applyZone(_DragTarget target, String zoneId) {
    if (_currentZoneFor(target) == zoneId) return;
    change(() {
      switch (target) {
        case _DragTarget.rightPocket:
          d.pocketPos = zoneId;
        case _DragTarget.leftPocket:
          d.leftPocketPos = zoneId;
        case _DragTarget.charm:
          d.charmPos = zoneId;
      }
    });
  }

  void _handleDragOnStage(Offset localPos, Size stageSize) {
    final target = dragTarget;
    if (target == null || stageSize.width <= 0 || stageSize.height <= 0) return;

    final nx = localPos.dx / stageSize.width;
    final ny = localPos.dy / stageSize.height;
    final zones = _validZonesFor(target);

    // Check if pointer is within the mountable bounding area of the backpack
    final inBounds = target == _DragTarget.charm
        ? (nx >= 0.24 && nx <= 0.76 && ny >= 0.14 && ny <= 0.80)
        : (nx >= 0.30 && nx <= 0.70 && ny >= 0.26 && ny <= 0.84);

    if (!inBounds) {
      if (!dragOutOfBounds) setState(() => dragOutOfBounds = true);
      return;
    }

    if (dragOutOfBounds) setState(() => dragOutOfBounds = false);

    String nearest = zones.first.id;
    double bestDist = double.infinity;
    for (final z in zones) {
      final dx = nx - z.normPos.dx;
      final dy = ny - z.normPos.dy;
      final dist = dx * dx + dy * dy;
      if (dist < bestDist) {
        bestDist = dist;
        nearest = z.id;
      }
    }
    _applyZone(target, nearest);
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

  Widget _conflictPriceBox(CompatibilityConflict conflict) {
    final delta = conflict.priceDelta;
    final sign = delta > 0 ? '+' : '';
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Hiện tại (${conflict.currentOption})'),
              Text(money(conflict.currentPrice)),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Mới (${conflict.requestedOption})'),
              Text(money(conflict.requestedPrice)),
            ],
          ),
          const Divider(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Chênh lệch',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(
                '$sign${money(delta)}',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: delta > 0 ? const Color(0xffe65100) : Colors.green,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> pocket(String next) async {
    if (next == 'Không gắn' && d.pocket == 'Túi bình nước' && d.waterBottle) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Tháo túi bình nước'),
          content: const Text(
            'Bạn đang gắn bình nước trong túi này. Tháo túi sẽ tự động tháo luôn bình nước (-45.000 đ).',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Giữ lại'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Tháo cả hai'),
            ),
          ],
        ),
      );
      if (confirm != true || !mounted) return;
      change(
        () {
          d.pocket = 'Không gắn';
          d.waterBottle = false;
          pendingConflict = null;
        },
        focusPart: 'Hông phải',
        targetAngle: d.swapSides ? 1.57 : -1.57,
      );
      return;
    }

    final conflict = checkPocketConflict(d, next);
    if (conflict != null) {
      setState(() {
        pendingConflict = conflict;
        activePartLabel = d.swapSides ? 'Hông trái' : 'Hông phải';
        _focusCamera(d.swapSides ? 1.57 : -1.57);
      });
      final replace = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(conflict.title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [Text(conflict.message), _conflictPriceBox(conflict)],
          ),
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
          if (next != 'Túi bình nước') d.waterBottle = false;
          pendingConflict = null;
        },
        focusPart: d.swapSides ? 'Hông trái' : 'Hông phải',
        targetAngle: d.swapSides ? 1.57 : -1.57,
      );
      return;
    }

    change(
      () {
        d.pocket = next;
        if (next != 'Túi bình nước') d.waterBottle = false;
        pendingConflict = null;
      },
      focusPart: d.swapSides ? 'Hông trái' : 'Hông phải',
      targetAngle: d.swapSides ? 1.57 : -1.57,
    );
  }

  Future<void> _toggleWaterBottle(bool enabled) async {
    if (enabled && d.pocket != 'Túi bình nước') {
      final addBoth = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Cần có Túi bình nước'),
          content: const Text(
            'Bình nước cần gắn vào Túi bình nước bên hông. Bạn có muốn tự động gắn thêm Túi bình nước (+40.000 đ) cùng Bình nước (+45.000 đ) không?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Gắn cả túi & bình'),
            ),
          ],
        ),
      );
      if (addBoth != true || !mounted) return;
      change(
        () {
          d.pocket = 'Túi bình nước';
          d.waterBottle = true;
          pendingConflict = null;
        },
        focusPart: d.swapSides ? 'Hông trái' : 'Hông phải',
        targetAngle: d.swapSides ? 1.57 : -1.57,
      );
      return;
    }
    change(
      () => d.waterBottle = enabled,
      focusPart: d.swapSides ? 'Hông trái' : 'Hông phải',
      targetAngle: d.swapSides ? 1.57 : -1.57,
    );
  }

  void _selectBodyColor(String colorName) {
    final hadRainCover = d.rainCover;
    change(
      () {
        d.color = colorName;
        if (hadRainCover) d.rainCover = false;
      },
      focusPart: 'Thân cặp',
      targetAngle: -.42,
    );
    if (hadRainCover && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã tạm ẩn áo trùm mưa để bạn xem rõ màu thân mới.'),
        ),
      );
    }
  }

  void _randomizeColors() {
    final rng = math.Random();
    final product = d.product;
    change(
      () {
        d.color = product
            .supportedColors[rng.nextInt(product.supportedColors.length)]
            .name;
        d.accentColor =
            defaultAccentColors[rng.nextInt(defaultAccentColors.length)].name;
        d.strapColor =
            defaultStrapColors[rng.nextInt(defaultStrapColors.length)].name;
        d.zipper = defaultZippers[rng.nextInt(defaultZippers.length)].name;
        if (d.rainCover) d.rainCover = false;
      },
      focusPart: 'Thân cặp',
      targetAngle: -.42,
    );
  }

  void _resetToDefault() {
    change(
      () {
        _applySnapshot(Design(d.model));
        pendingConflict = null;
        dragTarget = null;
        stageZoom = 1.0;
      },
      focusPart: 'Thân cặp',
      targetAngle: -.42,
    );
  }

  void _showPriceDetailsSheet(PriceBreakdown breakdown) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            Text(
              'Chi tiết báo giá · ${d.model}',
              style: Theme.of(ctx).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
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
            const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Tổng cộng',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              trailing: Text(
                money(breakdown.totalPrice),
                style: Theme.of(ctx).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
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
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [Text(conflict.message), _conflictPriceBox(conflict)],
          ),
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

  Widget swatches(
    Iterable<ColorOption> list,
    String current,
    ValueChanged<String> select,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 5,
      runSpacing: 5,
      children: [
        for (final c in list)
          Tooltip(
            message: c.name,
            child: Semantics(
              selected: c.name == current,
              button: true,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => select(c.name),
                child: Container(
                  width: 39,
                  height: 39,
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      width: 2,
                      color: current == c.name
                          ? scheme.primary
                          : Colors.transparent,
                    ),
                  ),
                  child: CircleAvatar(
                    backgroundColor: c.color,
                    backgroundImage: c.pattern == null
                        ? null
                        : ResizeImage(
                            AssetImage('assets/textures/${c.pattern}.png'),
                            width: 96,
                          ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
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
    final selectedLeftPocket = product.leftPocketByName(d.leftPocket);
    final selectedMaterial = materialByName(d.material);
    final charmAccessory = product.accessoryById('charm');
    final waterBottleAccessory = product.accessoryById('waterBottle');
    final rainCoverAccessory = product.accessoryById('rainCover');
    final reflectiveAccessory = product.accessoryById('reflective');
    final chestStrapAccessory = product.accessoryById('chestStrap');
    final backZipAccessory = product.accessoryById('backZip');
    final selectedZipLayout = zipperLayoutByName(d.zipperLayout);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        leadingWidth: 40,
        actionsPadding: EdgeInsets.zero,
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
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              '${product.tagline} · Size ${d.size} (${d.liters}L)',
              style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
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

          if (widget.cartButton != null) widget.cartButton!,
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _showPriceDetailsSheet(breakdown),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Tổng cộng',
                              style: Theme.of(context).textTheme.labelMedium,
                            ),
                            Text(
                              'Chi tiết ▲',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: scheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ],
                        ),
                        Text(
                          money(breakdown.totalPrice),
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Thêm vào giỏ',
                onPressed: () => widget.onCart(d),
                icon: const Icon(Icons.add_shopping_cart),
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
      body: _views(LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 860 && box.maxHeight >= 460;
          final stageHeight = wide
              ? (box.maxHeight - 150).clamp(240.0, 550.0)
              : (box.maxHeight * .42).clamp(0.0, 300.0);
          final stage = Container(
            key: const ValueKey('designer-stage'),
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
            child: LayoutBuilder(
              builder: (context, stageBox) {
                final stageSize = Size(stageBox.maxWidth, stageBox.maxHeight);
                final activeDrag = dragTarget;
                final zones = activeDrag == null
                    ? const <({String id, Offset normPos})>[]
                    : _validZonesFor(activeDrag);
                final selectedZone = activeDrag == null
                    ? ''
                    : _currentZoneFor(activeDrag);

                return Stack(
                  children: [
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onPanDown: activeDrag == null
                            ? null
                            : (e) => _handleDragOnStage(
                                e.localPosition,
                                stageSize,
                              ),
                        onPanUpdate: (e) {
                          if (activeDrag != null) {
                            _handleDragOnStage(e.localPosition, stageSize);
                          } else {
                            setState(() {
                              angle += e.delta.dx * .018;
                              pitch = (pitch + e.delta.dy * .01).clamp(
                                -0.55,
                                0.55,
                              );
                            });
                          }
                        },
                        onPanEnd: activeDrag == null
                            ? null
                            : (_) {
                                if (dragOutOfBounds) {
                                  setState(() => dragOutOfBounds = false);
                                }
                              },
                        child: Transform.scale(
                          scale: stageZoom,
                          child: StudioPreview(
                            d,
                            angle,
                            pitch: pitch,
                            surfaceKey: _studios.putIfAbsent(
                              d.model,
                              () => GlobalKey<StudioSurfaceState>(),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (activeDrag != null)
                      for (final z in zones)
                        Positioned(
                          left: z.normPos.dx * stageSize.width - 34,
                          top: z.normPos.dy * stageSize.height - 18,
                          child: IgnorePointer(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 140),
                              width: 68,
                              height: 36,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: selectedZone == z.id
                                    ? scheme.primary.withValues(alpha: 0.88)
                                    : Colors.white.withValues(alpha: 0.78),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: selectedZone == z.id
                                      ? Colors.white
                                      : scheme.primary,
                                  width: 2,
                                ),
                              ),
                              child: Text(
                                z.id,
                                style: TextStyle(
                                  color: selectedZone == z.id
                                      ? Colors.white
                                      : scheme.primary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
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
                      right: 12,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: dragOutOfBounds
                                    ? const Color(0xdde65100)
                                    : activeDrag != null
                                    ? scheme.primary.withValues(alpha: 0.9)
                                    : Colors.black.withValues(alpha: 0.38),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                child: Text(
                                  dragOutOfBounds
                                      ? 'Ngoài vùng gắn cho phép — kéo vào các ô sáng'
                                      : activeDrag != null
                                      ? 'Đang kéo vị trí · Thả vào ô hợp lệ'
                                      : 'Kéo ngang / dọc để xoay 3D',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ),
                          if (activeDrag != null) ...[
                            const SizedBox(width: 8),
                            FilledButton.tonal(
                              style: FilledButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                              ),
                              onPressed: () => setState(() {
                                dragTarget = null;
                                dragOutOfBounds = false;
                              }),
                              child: const Text('Xong'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          );
          final currentView = _viewAngleLabel;
          final cameraControls = Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Thu nhỏ 3D',
                      icon: const Icon(Icons.zoom_out, size: 20),
                      onPressed: stageZoom <= 0.8
                          ? null
                          : () => setState(
                              () => stageZoom = (stageZoom - 0.15).clamp(
                                0.8,
                                1.45,
                              ),
                            ),
                    ),
                    IconButton(
                      tooltip: 'Phóng to 3D',
                      icon: const Icon(Icons.zoom_in, size: 20),
                      onPressed: stageZoom >= 1.45
                          ? null
                          : () => setState(
                              () => stageZoom = (stageZoom + 0.15).clamp(
                                0.8,
                                1.45,
                              ),
                            ),
                    ),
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
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            minimumSize: const Size(0, 38),
                          ),
                          icon: const Icon(Icons.download, size: 18),
                          label: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Tải ảnh 4 mặt'),
                          ),
                          onPressed: () => fourViews(
                            context,
                            d.copy(),
                            _studios[d.model]?.currentState,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  spacing: 4,
                  children: [
                    for (final (label, target, flex) in const [
                      ('Mặt trước', 0.0, 10),
                      ('Góc 3/4', -.42, 8),
                      ('Hông phải', -1.57, 11),
                      ('Hông trái', 1.57, 10),
                      ('Mặt sau', math.pi, 8),
                    ])
                      Expanded(
                        flex: flex,
                        child: Semantics(
                          selected: currentView == label,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              minimumSize: const Size(0, 36),
                              backgroundColor: currentView == label
                                  ? scheme.primary.withValues(alpha: .08)
                                  : scheme.surface,
                              foregroundColor: currentView == label
                                  ? scheme.primary
                                  : scheme.onSurface,
                              side: BorderSide(
                                color: currentView == label
                                    ? scheme.primary
                                    : scheme.outlineVariant,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(9),
                              ),
                            ),
                            onPressed: () =>
                                setState(() => _focusCamera(target)),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                label,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
          Widget sideOptions(bool left) {
            final right = left == d.swapSides;
            final scale = left ? d.leftScale : d.rightScale;
            void adjust(VoidCallback action) => change(
              action,
              focusPart: right ? 'Hông phải' : 'Hông trái',
              targetAngle: right ? -1.57 : 1.57,
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                const Text('Màu túi'),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final c in defaultAccentColors)
                      ChoiceChip(
                        avatar: c.name == 'Đồng bộ'
                            ? const Icon(Icons.auto_awesome, size: 15)
                            : CircleAvatar(backgroundColor: c.color),
                        label: Text(c.name),
                        selected: (left ? d.leftColor : d.rightColor) == c.name,
                        onSelected: (_) => adjust(() {
                          if (left) {
                            d.leftTint = c.name;
                          } else {
                            d.rightTint = c.name;
                          }
                        }),
                      ),
                  ],
                ),
                Row(
                  children: [
                    Text('Kích thước ${(scale * 100).round()}%'),
                    Expanded(
                      child: Slider(
                        value: scale.clamp(.75, 1.3),
                        min: .75,
                        max: 1.3,
                        divisions: 11,
                        onChanged: (value) => adjust(() {
                          if (left) {
                            d.leftPocketScale = value;
                          } else {
                            d.rightPocketScale = value;
                          }
                        }),
                      ),
                    ),
                  ],
                ),
              ],
            );
          }

          String? price(int v) =>
              v == 0 ? null : '${v > 0 ? "+" : ""}${money(v)}';
          Widget accessory(
            AccessoryOption a,
            bool enabled,
            IconData icon,
            ValueChanged<bool> apply,
          ) => PartMenu(a.name, enabled ? 'Đã gắn' : 'Không gắn', [
            PartChoice('Không gắn', () => apply(false), icon: Icons.block),
            PartChoice(
              'Đã gắn',
              () => apply(true),
              icon: icon,
              price: price(a.surcharge),
            ),
          ], icon: icon);
          Widget positions(
            String title,
            String current,
            ValueChanged<String> apply, {
            bool charm = false,
          }) => PartMenu(title, current, [
            for (final pos
                in charm
                    ? const ['Trái', 'Phải', 'Đỉnh']
                    : const ['Trên', 'Giữa', 'Dưới'])
              PartChoice(
                pos,
                () => apply(pos),
                icon: switch (pos) {
                  'Trái' => Icons.arrow_back,
                  'Phải' => Icons.arrow_forward,
                  'Trên' || 'Đỉnh' => Icons.arrow_upward,
                  'Dưới' => Icons.arrow_downward,
                  _ => Icons.center_focus_strong,
                },
              ),
          ]);
          final preview = stage;
          final partTabs = Row(
            children: [
              for (final entry in const [
                'Thân',
                'Ngăn trước',
                'Túi hông',
                'Quai',
                'Phụ kiện',
              ].asMap().entries)
                Expanded(
                  flex: const [8, 15, 12, 8, 12][entry.key],
                  child: Semantics(
                    selected: section == entry.key,
                    button: true,
                    child: InkWell(
                      onTap: () => setState(() {
                        section = entry.key;
                        _focusCamera(
                          const [-.42, 0.0, -1.35, math.pi, 0.0][section],
                        );
                      }),
                      child: Container(
                        alignment: Alignment.center,
                        height: 42,
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: section == entry.key
                                  ? scheme.primary
                                  : scheme.outlineVariant,
                              width: section == entry.key ? 2 : 1,
                            ),
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            entry.value,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: section == entry.key
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
          final controls = <Widget>[
            if (inside) ...[
              const SizedBox(height: 12),
              _sectionCard(
                title: 'Màu lớp lót · ${d.lining}',
                child: swatches(
                  defaultColors.where((c) => c.pattern == null),
                  d.lining,
                  (v) => change(() => d.lining = v),
                ),
              ),
              SwitchListTile(
                title: const Text('Ngăn đệm'),
                subtitle: const Text('Sát lưng balo, có đai giữ'),
                secondary: const Icon(Icons.tablet_mac),
                value: d.sleeve,
                onChanged: (v) => change(() => d.sleeve = v),
              ),
              SwitchListTile(
                title: const Text('Túi khóa kéo bên trong'),
                secondary: const Icon(Icons.wallet_outlined),
                value: d.innerZip,
                onChanged: (v) => change(() => d.innerZip = v),
              ),
            ] else ...[
              if (!wide) cameraControls,
              if (pendingConflict != null)
                Card(
                  color: scheme.errorContainer,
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
                        _conflictPriceBox(pendingConflict!),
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
                ),

              if (section == 0) ...[
                PartMenu('Phối nhanh', null, [
                  for (final preset in const [
                    ('Tối giản', 'Cát', 'Đồng bộ', 'Canvas', 'Không gắn'),
                    ('Đi học', 'Navy', 'Đồng bộ', 'Canvas', 'Túi khóa kéo'),
                    ('Cuối tuần', 'Rêu', 'Đồng bộ', 'Canvas', 'Túi bình nước'),
                  ])
                    PartChoice(
                      preset.$1,
                      () => change(
                        () {
                          d.color = preset.$2;
                          d.leftTint = d.rightTint = null;
                          d.accentColor = preset.$3;
                          d.strapColor = 'Đồng bộ';
                          d.zipper = defaultZipper;
                          d.material = preset.$4;
                          if (!d.mini) d.pocket = preset.$5;
                          if (d.schoolAsset != null) {
                            d.frontPocket = preset.$1 != 'Tối giản';
                            d.waterBottle = false;
                            d.zipperLayout = 'Cơ bản';
                            d.rainCover = false;
                            d.backZip = false;
                            if (!d.frontPocket) {
                              d.casePosition = 'Không gắn';
                              d.sticker = 'Không gắn';
                              d.monogram = '';
                              _monogramCtrl.clear();
                            }
                          }
                          d.leftPocket = 'Không gắn';
                          d.reflective = false;
                          d.chestStrap = false;
                          pendingConflict = null;
                        },
                        focusPart: 'Thân cặp',
                        targetAngle: -.42,
                      ),
                      image: BagPreview(
                        Design(
                          d.model,
                          color: preset.$2,
                          accentColor: preset.$3,
                          pocket: preset.$5,
                        ),
                        -.35,
                      ),
                    ),
                ], icon: Icons.auto_awesome),

                _sectionCard(
                  title: 'Màu thân · ${d.color}',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      swatches(
                        product.supportedColors,
                        d.color,
                        _selectBodyColor,
                      ),
                      const SizedBox(height: 8),
                      ActionChip(
                        avatar: const Icon(Icons.shuffle_rounded, size: 16),
                        label: const Text('Phối màu ngẫu nhiên'),
                        onPressed: _randomizeColors,
                      ),
                      const SizedBox(height: 4),
                      ActionChip(
                        avatar: const Icon(Icons.restart_alt, size: 16),
                        label: const Text('Khôi phục mặc định'),
                        onPressed: _resetToDefault,
                      ),
                      const SizedBox(height: 12),
                      PartMenu('Chất liệu bề mặt', d.material, [
                        for (final m in defaultMaterials)
                          PartChoice(
                            m.name,
                            () => change(
                              () => d.material = m.name,
                              focusPart: 'Chất liệu',
                            ),
                            price: price(m.surcharge),
                            image: Image.asset(
                              m.swatchAsset,
                              cacheWidth: 128,
                              fit: BoxFit.cover,
                            ),
                            icon: switch (m.name) {
                              'Chống nước' => Icons.water_drop_outlined,
                              'Da PU' => Icons.layers_outlined,
                              _ => Icons.grid_4x4,
                            },
                          ),
                      ]),
                      const SizedBox(height: 8),
                      Text(
                        selectedMaterial.description,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 12),
                      PartMenu(
                        'Kích thước balo',
                        d.size == 'Tùy chỉnh'
                            ? d.size
                            : sizeByName(d.size).label,
                        [
                          for (final size in defaultSizes)
                            PartChoice(
                              size.label,
                              () => change(() {
                                d.size = size.name;
                                d.sizeScale = size.scale;
                              }, focusPart: 'Kích thước'),
                              price: price(size.surcharge),
                              image: Icon(
                                Icons.backpack_outlined,
                                size: 30 * size.scale,
                              ),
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
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      const Divider(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Tất cả kích thước',
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          TextButton(
                            onPressed: () => change(() {
                              d.size = 'M';
                              d.sizeScale = 1.0;
                              d.frontPocketScale = 1.0;
                              d.leftPocketScale = d.rightPocketScale = null;
                              d.sidePocketScale = 1.0;
                              d.strapWidthScale = 1.0;
                            }, focusPart: 'Kích thước'),
                            child: const Text('Đặt lại 100%'),
                          ),
                        ],
                      ),
                      if (rainCoverAccessory != null)
                        accessory(
                          rainCoverAccessory,
                          d.rainCover,
                          Icons.umbrella_outlined,
                          (v) => change(
                            () => d.rainCover = v,
                            focusPart: 'Thân cặp',
                            targetAngle: -.42,
                          ),
                        ),
                    ],
                  ),
                ),
              ] else if (section == 1) ...[
                _sectionCard(
                  title: 'Ngăn trước',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ngăn phụ mặt trước (+20.000 đ khi phối khác màu)',
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: scheme.onSurfaceVariant),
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
                                () {
                                  d.leftTint ??= d.leftColor;
                                  d.rightTint ??= d.rightColor;
                                  d.accentColor = c.name;
                                },
                                focusPart: 'Mặt trước',
                                targetAngle: 0,
                              ),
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
                                () {
                                  d.frontPocketScale = val;
                                },
                                focusPart: 'Mặt trước',
                                targetAngle: 0,
                              ),
                            ),
                          ),
                        ],
                      ),
                      positions(
                        'Vị trí ngăn trước',
                        d.frontPosition,
                        (pos) => change(
                          () => d.frontPosition = pos,
                          focusPart: 'Mặt trước',
                          targetAngle: 0,
                        ),
                      ),
                      PartMenu('Cặp túi nhỏ mặt trước', d.casePosition, [
                        for (final pos in ['Không gắn', 'Trên', 'Dưới'])
                          PartChoice(
                            pos,
                            () => change(
                              () => d.casePosition = pos,
                              focusPart: 'Mặt trước',
                              targetAngle: 0,
                            ),
                            icon: pos == 'Không gắn' ? Icons.block : null,
                            image: pos == 'Không gắn'
                                ? null
                                : BagPreview(d.copy()..casePosition = pos, 0),
                          ),
                      ]),
                      PartMenu(
                        'Kiểu khóa kéo',
                        d.schoolAsset != null && !d.frontPocket
                            ? 'Giữ nguyên mẫu'
                            : d.zipperLayout,
                        [
                          if (d.schoolAsset != null)
                            PartChoice(
                              'Giữ nguyên mẫu',
                              () => change(
                                () {
                                  d.frontPocket = false;
                                  d.zipperLayout = 'Cơ bản';
                                },
                                focusPart: 'Mặt trước',
                                targetAngle: 0,
                              ),
                              icon: Icons.block,
                            ),
                          for (final z in defaultZipperLayouts)
                            PartChoice(
                              z.name,
                              () => change(
                                () {
                                  d.zipperLayout = z.name;
                                  if (d.schoolAsset != null) {
                                    d.frontPocket = true;
                                  }
                                },
                                focusPart: 'Khóa kéo',
                                targetAngle: 0,
                              ),
                              price: price(z.surcharge),
                              icon: switch (z.name) {
                                'Hai tầng' => Icons.drag_handle,
                                'Dọc nhanh' => Icons.more_vert,
                                'Đa ngăn' => Icons.view_quilt_outlined,
                                _ => Icons.remove,
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        d.schoolAsset != null && !d.frontPocket
                            ? 'Bạn có thể đổi màu khóa gốc hoặc chọn kiểu khóa để gắn thêm.'
                            : selectedZipLayout.description,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      Text(
                        'Màu khóa kéo',
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final z in defaultZippers)
                            ChoiceChip(
                              key: ValueKey('zipper-${z.name}'),
                              showCheckmark: false,
                              avatar: CircleAvatar(
                                backgroundColor: z.color,
                                child: d.zipper == z.name
                                    ? Icon(
                                        Icons.check,
                                        size: 14,
                                        color: z.color.computeLuminance() > .45
                                            ? Colors.black
                                            : Colors.white,
                                      )
                                    : null,
                              ),
                              label: Text(
                                z.surcharge == 0
                                    ? z.name
                                    : '${z.name} (+${z.surcharge ~/ 1000}k)',
                              ),
                              selected: d.zipper == z.name,
                              onSelected: (_) => change(
                                () => d.zipper = z.name,
                                focusPart: 'Khóa kéo',
                                targetAngle: 0,
                              ),
                            ),
                        ],
                      ),
                      if (reflectiveAccessory != null)
                        accessory(
                          reflectiveAccessory,
                          d.reflective,
                          Icons.flare,
                          (v) => change(
                            () => d.reflective = v,
                            focusPart: 'Mặt trước',
                            targetAngle: 0,
                          ),
                        ),
                    ],
                  ),
                ),
              ] else if (section == 2) ...[
                Wrap(
                  children: [
                    TextButton(
                      onPressed: () => change(() {
                        if (d.schoolAsset != null) {
                          d.frontPocket = false;
                          d.leftPocket = 'Không gắn';
                          d.charm = false;
                          d.rainCover = false;
                          d.reflective = false;
                          d.backZip = false;
                          d.chestStrap = false;
                          d.zipperLayout = 'Cơ bản';
                          d.casePosition = 'Không gắn';
                          d.sticker = 'Không gắn';
                          d.monogram = '';
                          _monogramCtrl.clear();
                          d.swapSides = false;
                        }
                        d.pocket = 'Không gắn';
                        d.waterBottle = false;
                        d.leftTint = d.rightTint = null;
                        d.accentColor = 'Đồng bộ';
                        pendingConflict = null;
                      }, focusPart: 'Thân cặp'),
                      child: Text(
                        d.schoolAsset == null
                            ? d.mini
                                  ? 'Bỏ túi hông và màu nhấn'
                                  : 'Bỏ túi phải và màu nhấn'
                            : 'Tháo hết phụ kiện',
                      ),
                    ),
                  ],
                ),

                if (d.mini)
                  PartMenu('Gắn túi hông', d.pocketChoice, [
                    PartChoice(
                      'Không',
                      () => pocket('Không gắn'),
                      icon: Icons.block,
                    ),
                    PartChoice(
                      'Có',
                      () => pocket(miniSidePocket.name),
                      price: price(miniSidePocket.surcharge),
                      image: BagPreview(
                        Design(
                          'Mini',
                          color: d.color,
                          accentColor: 'Cát',
                          pocket: miniSidePocket.name,
                        ),
                        -1.12,
                      ),
                    ),
                  ], icon: Icons.shopping_bag_outlined)
                else
                  _sectionCard(
                    title: d.swapSides
                        ? 'Túi hông trái (đã đổi bên)'
                        : 'Túi hông phải',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        PartMenu('Chọn loại túi', d.pocket, [
                          for (final item in product.supportedPockets)
                            PartChoice(
                              item.name,
                              () => pocket(item.name),
                              price: price(item.surcharge),
                              icon: switch (item.name) {
                                'Túi bình nước' => Icons.local_drink_outlined,
                                'Túi khóa kéo' => Icons.work_outline,
                                'Túi lưới' => Icons.grid_on,
                                'Cổng sạc USB' => Icons.usb,
                                _ => Icons.block,
                              },
                            ),
                        ], icon: Icons.shopping_bag_outlined),
                        const SizedBox(height: 8),
                        Text(
                          selectedPocket.isNone
                              ? selectedPocket.description
                              : '${selectedPocket.description} (+${money(selectedPocket.surcharge)})',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                        if (d.pocket != 'Không gắn') ...[
                          const SizedBox(height: 8),
                          positions(
                            'Vị trí túi',
                            d.pocketPos,
                            (pos) => change(
                              () => d.pocketPos = pos,
                              focusPart: d.swapSides
                                  ? 'Hông trái'
                                  : 'Hông phải',
                              targetAngle: d.swapSides ? 1.57 : -1.57,
                            ),
                          ),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              ActionChip(
                                avatar: const Icon(Icons.open_with, size: 16),
                                label: Text(
                                  dragTarget == _DragTarget.rightPocket
                                      ? 'Đang kéo vị trí'
                                      : 'Kéo trên 3D',
                                ),
                                onPressed: () =>
                                    _startDragMode(_DragTarget.rightPocket),
                              ),
                              ActionChip(
                                avatar: const Icon(Icons.swap_horiz, size: 16),
                                label: Text(
                                  d.swapSides
                                      ? 'Về hông phải'
                                      : 'Đổi sang hông trái',
                                ),
                                onPressed: () => change(
                                  () => d.swapSides = !d.swapSides,
                                  focusPart: d.swapSides
                                      ? 'Hông phải'
                                      : 'Hông trái',
                                  targetAngle: d.swapSides ? -1.57 : 1.57,
                                ),
                              ),
                            ],
                          ),
                          sideOptions(false),
                        ],
                        if (waterBottleAccessory != null)
                          accessory(
                            waterBottleAccessory,
                            d.waterBottle,
                            Icons.local_drink_outlined,
                            (v) => _toggleWaterBottle(v),
                          ),
                      ],
                    ),
                  ),
                if (!d.mini)
                  _sectionCard(
                    title: d.swapSides
                        ? 'Túi & cổng hông phải (đã đổi bên)'
                        : 'Túi & cổng hông trái',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        PartMenu('Chọn loại túi', d.leftPocket, [
                          for (final item in product.supportedLeftPockets)
                            PartChoice(
                              item.name,
                              () => leftPocketSelect(item.name),
                              price: price(item.surcharge),
                              icon: switch (item.name) {
                                'Túi bình nước' => Icons.local_drink_outlined,
                                'Túi khóa kéo' => Icons.work_outline,
                                'Túi lưới' => Icons.grid_on,
                                'Cổng sạc USB' => Icons.usb,
                                _ => Icons.block,
                              },
                            ),
                        ], icon: Icons.shopping_bag_outlined),
                        const SizedBox(height: 8),
                        Text(
                          selectedLeftPocket.isNone
                              ? selectedLeftPocket.description
                              : '${selectedLeftPocket.description} (+${money(selectedLeftPocket.surcharge)})',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                        if (d.leftPocket != 'Không gắn') ...[
                          const SizedBox(height: 8),
                          positions(
                            'Vị trí túi',
                            d.leftPocketPos,
                            (pos) => change(
                              () => d.leftPocketPos = pos,
                              focusPart: d.swapSides
                                  ? 'Hông phải'
                                  : 'Hông trái',
                              targetAngle: d.swapSides ? -1.57 : 1.57,
                            ),
                          ),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              ActionChip(
                                avatar: const Icon(Icons.open_with, size: 16),
                                label: Text(
                                  dragTarget == _DragTarget.leftPocket
                                      ? 'Đang kéo vị trí'
                                      : 'Kéo trên 3D',
                                ),
                                onPressed: () =>
                                    _startDragMode(_DragTarget.leftPocket),
                              ),
                              ActionChip(
                                avatar: const Icon(Icons.swap_horiz, size: 16),
                                label: Text(
                                  d.swapSides
                                      ? 'Về hông trái'
                                      : 'Đổi sang hông phải',
                                ),
                                onPressed: () => change(
                                  () => d.swapSides = !d.swapSides,
                                  focusPart: d.swapSides
                                      ? 'Hông trái'
                                      : 'Hông phải',
                                  targetAngle: d.swapSides ? 1.57 : -1.57,
                                ),
                              ),
                            ],
                          ),
                          sideOptions(true),
                        ],
                      ],
                    ),
                  ),
              ] else if (section == 3) ...[
                _sectionCard(
                  title: 'Quai đeo & mặt sau',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Quai đeo & tay xách (tự quay ra mặt sau)',
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: scheme.onSurfaceVariant),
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
                      if (chestStrapAccessory != null)
                        accessory(
                          chestStrapAccessory,
                          d.chestStrap,
                          Icons.linear_scale,
                          (v) => change(
                            () => d.chestStrap = v,
                            focusPart: 'Mặt sau',
                            targetAngle: math.pi,
                          ),
                        ),
                      if (backZipAccessory != null)
                        accessory(
                          backZipAccessory,
                          d.backZip,
                          Icons.lock_outline,
                          (v) => change(
                            () => d.backZip = v,
                            focusPart: 'Mặt sau',
                            targetAngle: math.pi,
                          ),
                        ),
                    ],
                  ),
                ),
              ] else ...[
                _sectionCard(
                  title: 'Thêu tên, hình dán & móc khóa',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _monogramCtrl,
                        maxLength: 6,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          labelText:
                              'Thêu tên / Ký tự lên tag mặt trước (+30.000 đ)',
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
                      if (d.monogram.trim().isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Màu chữ:',
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(color: scheme.onSurfaceVariant),
                              ),
                              for (final mc in defaultMonogramColors)
                                ChoiceChip(
                                  avatar: CircleAvatar(
                                    backgroundColor: mc.color,
                                  ),
                                  label: Text(mc.name),
                                  selected: d.monogramColor == mc.name,
                                  onSelected: (_) => change(
                                    () => d.monogramColor = mc.name,
                                    focusPart: 'Thêu tên',
                                    targetAngle: 0,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                      PartMenu(
                        d.sticker == 'Không gắn' ? 'Thêm sticker' : 'Sticker',
                        d.sticker == 'Không gắn' ? null : d.sticker,
                        [
                          for (final st in defaultStickers)
                            PartChoice(
                              st.name,
                              () => change(
                                () => d.sticker = st.name,
                                focusPart: 'Mặt trước',
                                targetAngle: 0,
                              ),
                              price: price(st.surcharge),
                              image: st.symbol.isEmpty
                                  ? const Icon(Icons.block)
                                  : Image.asset(st.asset),
                            ),
                        ],
                        icon: Icons.emoji_emotions_outlined,
                      ),
                      if (charmAccessory != null) ...[
                        PartMenu(
                          d.charm ? 'Móc khóa' : 'Thêm móc khóa',
                          d.charm ? charmNames[d.charmId] : null,
                          [
                            for (int id = 0; id < charmNames.length; id++)
                              PartChoice(
                                charmNames[id],
                                () => change(
                                  () {
                                    d.charmId = id;
                                    d.charm = true;
                                  },
                                  focusPart: 'Mặt trước',
                                  targetAngle: 0,
                                ),
                                price: price(charmAccessory.surcharge),
                                image: Image.asset(
                                  'assets/laptop/charm$id.png',
                                ),
                              ),
                            if (d.charm)
                              PartChoice(
                                'Tháo móc khóa',
                                () => change(
                                  () => d.charm = false,
                                  focusPart: 'Mặt trước',
                                  targetAngle: 0,
                                ),
                                icon: Icons.remove_circle_outline,
                              ),
                          ],
                          icon: Icons.key,
                        ),
                        if (d.charm) ...[
                          positions(
                            'Vị trí móc khóa',
                            d.charmPos,
                            (pos) => change(
                              () => d.charmPos = pos,
                              focusPart: 'Mặt trước',
                              targetAngle: 0,
                            ),
                            charm: true,
                          ),
                          ActionChip(
                            avatar: const Icon(Icons.open_with, size: 16),
                            label: Text(
                              dragTarget == _DragTarget.charm
                                  ? 'Đang kéo vị trí'
                                  : 'Kéo trên 3D',
                            ),
                            onPressed: () => _startDragMode(_DragTarget.charm),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ],
            ],
            TextButton.icon(
              onPressed: _shareCurrent,
              icon: const Icon(Icons.share_outlined),
              label: const Text('Chia sẻ thiết kế'),
            ),
          ];
          final options = Column(
            children: [
              if (!inside) partTabs,
              Expanded(
                child: KeyedSubtree(
                  key: ValueKey((section, inside)),
                  child: ListView(
                    key: const ValueKey('designer-options'),
                    padding: const EdgeInsets.only(bottom: 16),
                    children: controls,
                  ),
                ),
              ),
            ],
          );
          if (!wide) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Column(
                children: [
                  if (box.maxHeight > 175) preview,
                  Expanded(child: options),
                ],
              ),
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
                      child: Column(
                        children: [
                          preview,
                          if (!inside)
                            Flexible(
                              child: SingleChildScrollView(
                                child: cameraControls,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(flex: 5, child: options),
                  ],
                ),
              ),
            ),
          );
        },
      )),
    );
  }

  Widget _views(Widget exterior) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: false,
                    label: Text('Bên ngoài'),
                    icon: Icon(Icons.view_in_ar),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text('Bên trong'),
                    icon: Icon(Icons.dashboard_outlined),
                  ),
                ],
                selected: {inside},
                showSelectedIcon: false,
                onSelectionChanged: (v) => setState(() => inside = v.first),
              ),
            ),
          ),
          Expanded(
            child: inside
                ? InteriorDesigner(
                    d.interior,
                    PocketGuide(d.liters),
                    (layout) =>
                        change(() => d.interior = List.unmodifiable(layout)),
                  )
                : exterior,
          ),
        ],
      );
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
  final surfaceKey = GlobalKey<StudioSurfaceState>();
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
    appBar: AppBar(
      title: Text('${widget.design.model} · 360°'),
      actions: [
        IconButton(
          tooltip: 'Xuất thẻ PNG',
          icon: const Icon(Icons.image_outlined),
          onPressed: () => exportCard(
            context,
            widget.design,
            angle + spin.value * 2 * math.pi,
            surfaceKey.currentState,
          ),
        ),
      ],
    ),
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
                    child: StudioPreview(
                      widget.design,
                      angle + spin.value * 2 * math.pi,
                      pitch: pitch,
                      surfaceKey: surfaceKey,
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

Future<CustomPainter> exportPainter(Design d, double angle) async {
  return LaptopPreview.painterFor(d, angle);
}

Future<void> exportCard(
  BuildContext context,
  Design design,
  double angle,
  StudioSurfaceState? studio,
) async {
  try {
    ui.Image? capture;
    if (design.hasStudio && studio != null) {
      try {
        final data = await studio.snapshot();
        if (data != null) {
          final codec = await ui.instantiateImageCodec(base64Decode(data));
          capture = (await codec.getNextFrame()).image;
          codec.dispose();
        }
      } catch (_) {
        // Fall back to the offline painter on context loss.
      }
    }
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawColor(design.product.previewBgColor, BlendMode.src);
    void label(String text, double y, double size, {int lines = 1}) {
      final caption = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: const Color(0xff16392e),
            fontSize: size,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: lines,
        ellipsis: '…',
      )..layout(maxWidth: 956);
      caption.paint(canvas, Offset(62, y));
      caption.dispose();
    }

    label('PACKCRAFT   /   STUDIO', 54, 30);
    canvas.save();
    canvas.translate(0, 100);
    if (capture != null) {
      paintImage(
        canvas: canvas,
        rect: const Rect.fromLTWH(0, 0, 1080, 780),
        image: capture,
        fit: BoxFit.contain,
      );
    } else {
      (await exportPainter(design, angle)).paint(canvas, const Size(1080, 780));
    }
    canvas.restore();
    label(design.name.isEmpty ? design.model : design.name, 900, 62);
    label(
      '${design.model} · ${design.liters} L · ${design.color} · ${design.material}',
      1000,
      34,
    );
    label(
      'Hông phải: ${design.pocket}   /   Hông trái: ${design.leftPocket}',
      1056,
      28,
    );
    label(design.accessorySummary, 1110, 28, lines: 3);
    label(money(design.total), 1240, 48);
    final picture = recorder.endRecording();
    final image = await picture.toImage(1080, 1350);
    picture.dispose();
    capture?.dispose();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (!context.mounted || bytes == null) return;
    final box = context.findRenderObject() as RenderBox;
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(bytes.buffer.asUint8List(), mimeType: 'image/png'),
        ],
        fileNameOverrides: ['PackCraft-${design.model}.png'],
        sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể xuất ảnh trên thiết bị này.')),
      );
    }
  }
}

Future<void> fourViews(
  BuildContext context,
  Design d, [
  StudioSurfaceState? studio,
]) async {
  final captures = <ui.Image>[];
  if (d.hasStudio) {
    try {
      for (var i = 0; i < 4; i++) {
        final data = await studio?.snapshot(-math.pi * i / 2);
        if (data == null) throw StateError('3D unavailable');
        final codec = await ui.instantiateImageCodec(base64Decode(data));
        try {
          captures.add((await codec.getNextFrame()).image);
        } finally {
          codec.dispose();
        }
      }
    } catch (_) {
      for (final img in captures) {
        img.dispose();
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Chưa tải được mẫu 3D. Hãy thử lại khi balo hiển thị.',
            ),
          ),
        );
      }
      return;
    }
  }
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawColor(d.product.previewBgColor, BlendMode.src);
  const labels = ['Mặt trước', 'Hông phải', 'Mặt sau', 'Hông trái'];
  for (var i = 0; i < 4; i++) {
    canvas.save();
    canvas.translate((i % 2) * 900.0, (i ~/ 2) * 1000.0);
    canvas.save();
    if (captures.isEmpty) {
      (await exportPainter(
        d,
        -math.pi * i / 2,
      )).paint(canvas, const Size(900, 900));
    } else {
      paintImage(
        canvas: canvas,
        rect: const Rect.fromLTWH(0, 0, 900, 900),
        image: captures[i],
        fit: BoxFit.contain,
      );
    }
    canvas.restore();
    final label = TextPainter(
      text: TextSpan(
        text: labels[i],
        style: const TextStyle(
          color: Color(0xff17372a),
          fontSize: 36,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(canvas, Offset(450 - label.width / 2, 918));
    label.dispose();
    canvas.restore();
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage(1800, 2000);
  for (final img in captures) {
    img.dispose();
  }
  picture.dispose();
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await downloadViews(
      data!.buffer.asUint8List(),
      'PackCraft-${d.model}-4-mat.png',
    );
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể xuất ảnh, vui lòng thử lại.')),
      );
    }
  } finally {
    image.dispose();
  }
}
