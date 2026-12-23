import 'package:material_ui/material_ui.dart';

import 'design.dart';

class InteriorDesigner extends StatefulWidget {
  const InteriorDesigner(this.items, this.guide, this.update, {super.key});
  final PocketGuide guide;
  final List<InnerPocket> items;
  final ValueChanged<List<InnerPocket>> update;
  @override
  State<InteriorDesigner> createState() => _InteriorState();
}

class _InteriorState extends State<InteriorDesigner> {
  int selected = 0;
  int side = 1;
  bool full = false, adding = false;
  InnerPocket? live;
  Offset delta = Offset.zero;
  List<InnerPocket> get items => widget.items;
  bool get valid => selected >= 0 && selected < items.length;
  void choose(int i) => setState(() {
    selected = i;
    live = null;
    delta = Offset.zero;
  });
  Future<void> put(int type, {int? panel, Offset? at}) async {
    final list = items.toList();
    if (valid && panel == null) {
      final p = list[selected];
      final replacement = widget.guide.normalize((
        type: type,
        side: p.side,
        rect: p.rect,
      ));
      if (!clear(replacement, {selected})) {
        final free = vacancy(replacement, {selected});
        if (!await confirmFit(
              'Ngăn mới cần thêm diện tích để vừa ' +
                  widget.guide.label(type, widget.guide.minimum(type)) +
                  '.',
              free == null ? null : 'Dùng chỗ trống',
            ) ||
            !mounted ||
            free == null)
          return;
        list[selected] = free;
      } else {
        list[selected] = replacement;
      }
    } else {
      final size = widget.guide.minimum(type);
      final center = at ?? const Offset(.5, .5);
      list.add((
        type: type,
        side: panel ?? side,
        rect: fit(
          center.dx - size.width / 2,
          center.dy - size.height / 2,
          size,
        ),
      ));
      if (!clear(list.last, {})) {
        final desired = list.last;
        final free =
            vacancy(desired, {}) ??
            vacancy((
              type: type,
              side: 1 - desired.side,
              rect: desired.rect,
            ), {});
        if (!await confirmFit(
              free == null
                  ? 'Cả hai mặt đều thiếu chỗ. Hãy dời hoặc bỏ một ngăn trước khi thêm.'
                  : free.side != desired.side
                  ? 'Mặt này đã kín. Bạn muốn thêm ngăn sang mặt còn lại?'
                  : 'Chỗ này đã có ngăn. Bạn muốn thêm vào khoảng trống gần nhất?',
              free == null ? null : 'Dùng chỗ trống',
            ) ||
            !mounted ||
            free == null)
          return;
        list.last = free;
      }
      choose(list.length - 1);
    }
    widget.update(list);
  }

  Rect fit(double x, double y, Size size) =>
      Offset(
        x.clamp(0.0, 1 - size.width).toDouble(),
        y.clamp(0.0, 1 - size.height).toDouble(),
      ) &
      size;

  final surface = GlobalKey();
  Offset? pointer;
  bool clear(InnerPocket p, Set<int> skip) {
    for (int i = 0; i < items.length; i++) {
      if (skip.contains(i) || items[i].side != p.side) continue;
      final overlap = p.rect.intersect(items[i].rect);
      if (overlap.width > 1e-6 && overlap.height > 1e-6) return false;
    }
    return true;
  }

  // Search the edges of existing pockets for the nearest unused space.
  InnerPocket? vacancy(InnerPocket p, Set<int> skip) {
    final r = p.rect;
    final xs = {0.0, r.left, 1 - r.width}, ys = {0.0, r.top, 1 - r.height};
    for (final q in items.where((e) => e.side == p.side)) {
      xs.addAll([q.rect.right, q.rect.left - r.width]);
      ys.addAll([q.rect.bottom, q.rect.top - r.height]);
    }
    InnerPocket? best;
    double distance = double.infinity;
    for (final x in xs)
      for (final y in ys) {
        final rect = fit(x, y, r.size);
        final candidate = (type: p.type, side: p.side, rect: rect);
        final d = (rect.center - r.center).distanceSquared;
        if (d < distance && clear(candidate, skip)) {
          best = candidate;
          distance = d;
        }
      }
    return best;
  }

  Future<bool> confirmFit(String message, String? action) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Ngăn không vừa'),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Giữ nguyên'),
              ),
              if (action != null)
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(action),
                ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> commit({bool resize = false}) async {
    final p = live;
    final i = selected;
    final hit = pointer;
    choose(i);
    if (p == null || !valid || items[i] == p) return;
    final old = items[i];
    final list = items.toList();
    final j = resize
        ? -1
        : items.indexWhere(
            (q) =>
                q.side == p.side &&
                q.rect.contains(hit ?? p.rect.center) &&
                q != old,
          );
    if (j >= 0) {
      final other = items[j];
      InnerPocket place(
        InnerPocket source,
        InnerPocket target, {
        bool shrink = false,
      }) {
        final box = target.rect;
        final size = source.rect.size;
        final w = shrink && size.width > box.width ? box.width : size.width;
        final h = shrink && size.height > box.height ? box.height : size.height;
        final safe = widget.guide.enforce(source.type, Size(w, h));
        return (
          type: source.type,
          side: target.side,
          rect: fit(
            box.center.dx - safe.width / 2,
            box.center.dy - safe.height / 2,
            safe,
          ),
        );
      }

      bool fits() =>
          clear(list[i], {i, j}) &&
          clear(list[j], {i, j}) &&
          (list[i].side != list[j].side ||
              !list[i].rect.deflate(.000001).overlaps(list[j].rect));
      list[i] = place(old, other);
      list[j] = place(other, old);
      if (!fits()) {
        list[i] = place(old, other, shrink: true);
        list[j] = place(other, old, shrink: true);
        final ok = fits();
        if (!await confirmFit(
              pocketTypes[old.type] +
                  ' và ' +
                  pocketTypes[other.type] +
                  (ok
                      ? ' sẽ chồng lên ngăn khác nếu giữ kích thước. Bạn muốn thu nhỏ phần vượt quá để đổi chỗ?'
                      : ' không đủ chỗ. Hãy thu nhỏ hoặc dời các ngăn xung quanh.'),
              ok ? 'Thu nhỏ và đổi chỗ' : null,
            ) ||
            !mounted)
          return;
      }
    } else if (clear(p, {i})) {
      list[i] = p;
    } else {
      final free = vacancy(p, {i});
      if (!await confirmFit(
            'Vị trí này chồng lên ngăn khác. ' +
                (free == null
                    ? 'Hãy giảm kích thước ngăn.'
                    : 'Bạn muốn chuyển đến khoảng trống gần nhất trên cùng mặt?'),
            free == null ? null : 'Dùng chỗ trống',
          ) ||
          !mounted ||
          free == null)
        return;
      list[i] = free;
    }
    widget.update(list);
  }

  Widget pocket(int i, double w, double h, double pitch) {
    final active = selected == i;
    final p = active && live != null ? live! : items[i];
    final r = p.rect;
    final primary = Theme.of(context).colorScheme.primary;
    void drag(DragUpdateDetails e, bool resize) {
      delta += e.delta;
      final local = (surface.currentContext!.findRenderObject() as RenderBox)
          .globalToLocal(e.globalPosition);

      final base = items[i];
      final b = base.rect;
      final x = b.left + delta.dx / w;
      final y = b.top + delta.dy / h;
      final target = resize ? base.side : (local.dx > (pitch + w) / 2 ? 1 : 0);
      pointer = Offset((local.dx - target * pitch) / w, local.dy / h);
      final min = widget.guide.minimum(base.type);
      final next = resize
          ? Rect.fromLTWH(
              b.left,
              b.top,
              (b.width + delta.dx / w)
                  .clamp(min.width, (1 - b.left).clamp(min.width, 1.0))
                  .toDouble(),
              (b.height + delta.dy / h)
                  .clamp(min.height, (1 - b.top).clamp(min.height, 1.0))
                  .toDouble(),
            )
          : fit(x + (base.side - target) * pitch / w, y, b.size);
      setState(() => live = (type: p.type, side: target, rect: next));
    }

    return Positioned(
      key: ValueKey('part-$i'),
      left: p.side * pitch + r.left * w,
      top: r.top * h,
      width: r.width * w,
      height: r.height * h,
      child: IgnorePointer(
        ignoring: adding,
        child: Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              key: ValueKey('slot-$i'),
              behavior: HitTestBehavior.opaque,
              onTap: () => choose(i),
              onPanDown: (_) => choose(i),
              onPanUpdate: (e) => drag(e, false),
              onPanEnd: (_) => commit(),
              onPanCancel: () => choose(i),
              child: Container(
                foregroundDecoration: active
                    ? BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: primary, width: 2),
                      )
                    : null,
                child: CustomPaint(painter: _SewnPocket(p.type)),
              ),
            ),
            if (active)
              Positioned(
                right: 0,
                top: 0,
                child: Tooltip(
                  message: 'Xóa ngăn',
                  child: GestureDetector(
                    key: const ValueKey('delete-pocket'),
                    onTap: removeSelected,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: const BoxDecoration(
                        color: Colors.black87,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ),
              ),
            if (active)
              Positioned(
                right: 0,
                bottom: 0,
                child: GestureDetector(
                  key: const ValueKey('resize'),
                  behavior: HitTestBehavior.opaque,
                  onPanDown: (_) => choose(i),
                  onPanUpdate: (e) => drag(e, true),
                  onPanEnd: (_) => commit(resize: true),
                  onPanCancel: () => choose(i),
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.open_in_full,
                      size: 15,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void removeSelected() {
    if (!valid) return;
    side = items[selected].side;
    final next = items.toList()..removeAt(selected);
    choose(-1);
    widget.update(next);
  }

  String details(InnerPocket p) {
    final size = p.rect.size;
    final panel = widget.guide.panel;
    return 'Ước tính · ' +
        widget.guide.label(p.type, size) +
        ' · ' +
        (size.width * panel.width).toStringAsFixed(1) +
        ' × ' +
        (size.height * panel.height).toStringAsFixed(1) +
        ' cm';
  }

  Widget board() => Center(
    child: AspectRatio(
      aspectRatio: 1.4,
      child: LayoutBuilder(
        builder: (context, c) {
          final width = c.maxWidth;
          final w = width * .37, h = c.maxHeight * .76, pitch = width * .526;
          return ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Stack(
              children: [
                for (int j = 0; j < 2; j++)
                  Positioned(
                    left: width * .012 + j * pitch,
                    top: c.maxHeight * .018,
                    width: width * .45,
                    height: c.maxHeight * .964,
                    child: CustomPaint(
                      key: ValueKey('lining-$j'),
                      painter: const _Lining(),
                    ),
                  ),
                Positioned(
                  left: width * .052,
                  top: c.maxHeight * .152,
                  key: surface,
                  width: pitch + w,
                  height: h,
                  child: Stack(
                    children: [
                      for (int j = 0; j < 2; j++)
                        Positioned(
                          left: j * pitch,
                          top: 0,
                          width: w,
                          height: h,
                          child: Builder(
                            builder: (ctx) => DragTarget<int>(
                              onAcceptWithDetails: (e) {
                                final pos =
                                    (ctx.findRenderObject() as RenderBox)
                                        .globalToLocal(e.offset);
                                put(
                                  e.data,
                                  panel: j,
                                  at: Offset(pos.dx / w, pos.dy / h),
                                );
                              },
                              builder: (_, hover, __) => GestureDetector(
                                onTap: () {
                                  side = j;
                                  choose(-1);
                                },
                                child: ColoredBox(
                                  color: hover.isEmpty
                                      ? Colors.transparent
                                      : Colors.teal.withValues(alpha: .2),
                                ),
                              ),
                            ),
                          ),
                        ),
                      for (int i = 0; i < items.length; i++)
                        if (selected != i) pocket(i, w, h, pitch),
                      if (valid) pocket(selected, w, h, pitch),
                    ],
                  ),
                ),
                Positioned(
                  right: 0,
                  top: 0,
                  child: IconButton.filledTonal(
                    tooltip: full ? 'Thu nhỏ' : 'Phóng to',
                    onPressed: () => setState(() => full = !full),
                    icon: Icon(full ? Icons.fullscreen_exit : Icons.fullscreen),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final current = valid ? items[selected].type : -1;
    final overlap = items.asMap().entries.any((e) => !clear(e.value, {e.key}));
    final options = ListView(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                valid
                    ? pocketTypes[current]
                    : 'Thêm bên ' + (side == 0 ? 'trái' : 'phải'),
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            TextButton.icon(
              onPressed: () => choose(-1),
              icon: const Icon(Icons.add),
              label: const Text('Thêm ngăn'),
            ),
            if (valid)
              TextButton(
                onPressed: removeSelected,
                child: const Text('Bỏ ngăn'),
              ),
          ],
        ),
        if (overlap)
          Text(
            'Có ngăn bị chồng sau khi áp dụng kích thước tối thiểu. Chọn ngăn bên dưới để dời hoặc bỏ.',
            style: TextStyle(color: scheme.error),
          ),
        if (valid)
          Text(
            details(live ?? items[selected]),
            style: TextStyle(
              color: scheme.primary,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        const Text(
          'Thả lên ngăn khác để đổi chỗ. Kéo góc để đổi kích thước. Kéo mẫu lên balo để thêm.',
          style: TextStyle(fontSize: 12),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, c) => Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (int i = 0; i < pocketTypes.length; i++)
                SizedBox(
                  width: (c.maxWidth - 12) / 3,
                  child: Draggable<int>(
                    key: ValueKey('catalog-$i'),
                    data: i,
                    dragAnchorStrategy: pointerDragAnchorStrategy,
                    onDragStarted: () => setState(() => adding = true),
                    onDragEnd: (_) => setState(() => adding = false),

                    feedback: SizedBox(
                      width: 105,
                      height: 70,
                      child: _Pocket(i),
                    ),
                    child: Material(
                      color: i == current
                          ? scheme.primaryContainer
                          : scheme.surfaceContainerLow,
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: i == current
                              ? scheme.primary
                              : scheme.outlineVariant,
                        ),
                      ),
                      child: InkWell(
                        onTap: () => put(i),
                        child: Padding(
                          padding: const EdgeInsets.all(5),
                          child: Column(
                            children: [
                              SizedBox(height: 36, child: _Pocket(i)),
                              Text(
                                pocketTypes[i],
                                textAlign: TextAlign.center,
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
        ),

        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'Mỗi chiều tối thiểu 25% mặt trong. Cỡ màn hình chỉ tham khảo. Đối chiếu thân máy với kích thước ngăn (rộng × cao).',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        Wrap(
          spacing: 6,
          children: [
            for (int i = 0; i < items.length; i++)
              ChoiceChip(
                label: Text(
                  (items[i].side == 0 ? 'Trái · ' : 'Phải · ') +
                      pocketTypes[items[i].type],
                ),
                selected: i == selected,
                onSelected: (_) => choose(i),
              ),
          ],
        ),
        TextButton(
          onPressed: () {
            choose(0);
            widget.update(defaultInterior);
          },
          child: const Text('Khôi phục bố cục mặc định'),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: LayoutBuilder(
        builder: (context, c) {
          if (full) return board();
          if (c.maxWidth > 640)
            return Row(
              children: [
                Expanded(child: board()),
                const SizedBox(width: 16),
                Expanded(child: options),
              ],
            );
          return Column(
            children: [
              SizedBox(height: c.maxHeight * .5, child: board()),
              Expanded(child: options),
            ],
          );
        },
      ),
    );
  }
}

class _Pocket extends StatelessWidget {
  const _Pocket(this.type);
  final int type;
  @override
  Widget build(BuildContext context) => Center(
    child: AspectRatio(
      aspectRatio: 1.6,
      child: LayoutBuilder(
        builder: (context, c) {
          // Two columns and three rows in the transparent pocket atlas.
          final w = c.maxWidth;
          final center = const [.185, .5, .822][type ~/ 2];
          return Stack(
            children: [
              Positioned(
                left: type.isEven ? 0 : -w,
                top: c.maxHeight / 2 - center * 2 * w,
                width: 2 * w,
                height: 2 * w,
                child: Image.asset('assets/interior/pockets.png'),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _Lining extends CustomPainter {
  const _Lining();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final bounds = Offset.zero & size;
    final shell = RRect.fromRectAndCorners(
      bounds,
      topLeft: Radius.elliptical(.46 * w, .30 * h),
      topRight: Radius.elliptical(.46 * w, .30 * h),
      bottomLeft: Radius.circular(.18 * w),
      bottomRight: Radius.circular(.18 * w),
    );
    canvas.drawShadow(Path()..addRRect(shell), Colors.black54, 3, false);
    canvas.drawRRect(shell, Paint()..color = const Color(0xff282832));
    canvas.drawRRect(
      shell.deflate(w * .014),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xffaaa8b1),
    );
    canvas.drawRRect(
      shell.deflate(w * .028),
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xff4d4b57),
            Color(0xffa5a3ad),
            Color(0xff83828f),
            Color(0xffa2a0aa),
            Color(0xff44414e),
          ],
          stops: [0, .1, .48, .9, 1],
        ).createShader(bounds),
    );
    final inner = shell.deflate(w * .07);
    canvas.drawRRect(
      inner,
      Paint()
        ..shader = const RadialGradient(
          radius: .68,
          colors: [Color(0xffaaa9b3), Color(0xff858491), Color(0xff585764)],
        ).createShader(bounds),
    );
    canvas.drawRRect(
      inner,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .9
        ..color = Colors.black38,
    );
    for (final metric
        in (Path()..addRRect(shell.deflate(.045 * w))).computeMetrics()) {
      for (double d = 0; d < metric.length; d += 4) {
        canvas.drawPath(
          metric.extractPath(d, d + 2),
          Paint()
            ..color = Colors.white54
            ..style = PaintingStyle.stroke
            ..strokeWidth = .65,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Lining old) => false;
}

class _SewnPocket extends CustomPainter {
  const _SewnPocket(this.type);
  final int type;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final area = Offset.zero & size;
    canvas.save();
    canvas.clipRect(area);
    void fabric(Rect r, List<Color> colors, {double radius = 3}) {
      final shape = RRect.fromRectAndRadius(r, Radius.circular(radius));
      canvas.drawRRect(
        shape,
        Paint()..shader = LinearGradient(colors: colors).createShader(r),
      );
      canvas.drawRRect(
        shape,
        Paint()
          ..color = Colors.black38
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }

    const cloth = [
      Color(0xff686775),
      Color(0xffa5a4af),
      Color(0xff94939e),
      Color(0xff777683),
    ];
    const trim = [Color(0xff35343e), Color(0xff595864), Color(0xff302f38)];
    final y = type == 0
        ? h * .38
        : type == 5
        ? h * .16
        : 1.0;
    if (type == 0 || type == 5)
      fabric(
        Rect.fromLTRB(.08 * w, 2, .92 * w, h * .82),
        type == 0
            ? [
                const Color(0xffb9bac4),
                const Color(0xffe4e4e9),
                const Color(0xff93949f),
              ]
            : trim,
        radius: 6,
      );
    final n = type == 4 ? 3 : 1;
    for (int i = 0; i < n; i++) {
      fabric(
        Rect.fromLTRB(i * w / n + .5, y, (i + 1) * w / n - .5, h - .5),
        cloth,
        radius: 4,
      );
    }
    if (type == 2 || type == 3) {
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(2, 3, w - 2, h * .9));
      for (double x = -h; x < w + h; x += 5) {
        for (final sign in [-1, 1]) {
          canvas.drawLine(
            Offset(x, 0),
            Offset(x + sign * h, h),
            Paint()
              ..color = Colors.white38
              ..strokeWidth = .8,
          );
        }
      }
      canvas.restore();
    }
    for (double x = 3; x < w - 3; x += 4) {
      canvas.drawLine(
        Offset(x, y + 4),
        Offset(x + 2, y + 4),
        Paint()
          ..color = Colors.white70
          ..strokeWidth = .7,
      );
    }
    if (type == 0)
      fabric(Rect.fromLTWH(w * .425, 0, w * .15, h * .64), trim, radius: 1);
    if (type == 3) {
      fabric(Rect.fromLTWH(0, h * .60, w, h * .15), trim);
      for (double x = 2; x < w; x += 2)
        canvas.drawLine(
          Offset(x, h * .65),
          Offset(x, h * .71),
          Paint()
            ..color = Colors.white54
            ..strokeWidth = .7,
        );
      fabric(Rect.fromLTWH(.81 * w, .57 * h, .07 * w, .39 * h), trim);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SewnPocket old) => type != old.type;
}
