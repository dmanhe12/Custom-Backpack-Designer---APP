import 'package:material_ui/material_ui.dart';

import 'design.dart';
import 'preview.dart';

class Designer extends StatefulWidget {
  const Designer(
    this.design, {
    required this.onDraft,
    required this.onSave,
    super.key,
  });
  final Design design;
  final ValueChanged<Design> onDraft, onSave;
  @override
  State<Designer> createState() => _DesignerState();
}

class _DesignerState extends State<Designer> {
  Design get d => widget.design;
  double angle = -.42;

  void change(VoidCallback update) {
    setState(update);
    widget.onDraft(d);
  }

  Future<void> pocket(String next) async {
    if (next != d.pocket && next != 'Không gắn' && d.pocket != 'Không gắn') {
      final replace = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Vị trí hông phải đã có túi'),
          content: Text(
            '${d.pocket} và ${next.toLowerCase()} cùng dùng một vị trí. Thay túi hiện tại để gắn túi mới.',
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
    }
    change(() => d.pocket = next);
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
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final product = d.product;
    final breakdown = calculatePrice(d);
    final selectedPocket = product.pocketByName(d.pocket);
    final charmAccessory = product.accessoryById('charm');

    return Scaffold(
      appBar: AppBar(title: Text('Thiết kế ${d.model}')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                height: 240,
                decoration: BoxDecoration(
                  color: product.previewBgColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: GestureDetector(
                  onHorizontalDragUpdate: (e) =>
                      setState(() => angle += e.delta.dx * .018),
                  child: BagPreview(d, angle),
                ),
              ),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('Kéo để xoay'),
                  TextButton(
                    onPressed: () => setState(() => angle = 0),
                    child: const Text('Mặt trước'),
                  ),
                  TextButton(
                    onPressed: () => setState(() => angle = -1.57),
                    child: const Text('Hông phải'),
                  ),
                ],
              ),
              Text(
                '${d.model} · ${d.liters} lít',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              const Text('Màu thân cặp'),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in product.supportedColors)
                    ChoiceChip(
                      avatar: CircleAvatar(backgroundColor: c.color),
                      label: Text(c.name),
                      selected: d.color == c.name,
                      onSelected: (_) => change(() => d.color = c.name),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              const Text('Túi hông phải'),
              const SizedBox(height: 6),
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
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  selectedPocket.isNone
                      ? selectedPocket.description
                      : '${selectedPocket.description} (+${money(selectedPocket.surcharge)})',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (charmAccessory != null)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${charmAccessory.name} (${charmAccessory.slot.label})',
                  ),
                  subtitle: Text(
                    '${charmAccessory.description} · +${money(charmAccessory.surcharge)}',
                  ),
                  value: d.charm,
                  onChanged: (v) => change(() => d.charm = v!),
                ),
              const Divider(),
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
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tổng cộng'),
                trailing: Text(
                  money(breakdown.totalPrice),
                  style: Theme.of(context).textTheme.titleLarge,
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
    );
  }
}
