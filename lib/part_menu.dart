import 'package:material_ui/material_ui.dart';

class PartChoice {
  const PartChoice(this.name, this.select, {this.image, this.icon, this.price});
  final String name;
  final VoidCallback select;
  final Widget? image;
  final IconData? icon;
  final String? price;
}

class PartMenu extends StatefulWidget {
  const PartMenu(
    this.title,
    this.current,
    this.items, {
    super.key,
    this.icon = Icons.tune,
  });
  final String title;
  final String? current;
  final List<PartChoice> items;
  final IconData icon;
  @override
  State<PartMenu> createState() => _PartMenuState();
}

class _PartMenuState extends State<PartMenu> {
  bool open = false;
  void toggle() {
    setState(() => open = !open);
    if (open) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && open) {
          Scrollable.ensureVisible(
            context,
            alignment: 0,
            duration: const Duration(milliseconds: 160),
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final value = widget.current;
    final selected = widget.items
        .where((item) => item.name == value)
        .firstOrNull;
    Widget thumbnail(PartChoice? item, double size) => SizedBox.square(
      dimension: size,
      child: item?.image != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: item!.image,
            )
          : Icon(item?.icon ?? widget.icon, size: 22, color: scheme.primary),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          Material(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
            child: Semantics(
              expanded: open,
              button: true,
              child: InkWell(
                onTap: toggle,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  child: Row(
                    children: [
                      thumbnail(selected, 32),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.title,
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                            if (value != null)
                              Text(
                                value,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: scheme.primary),
                              ),
                          ],
                        ),
                      ),
                      Icon(open ? Icons.expand_less : Icons.expand_more),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: LayoutBuilder(
                builder: (context, c) {
                  final columns =
                      c.maxWidth < 252 ||
                          MediaQuery.textScalerOf(context).scale(14) > 19
                      ? 1
                      : 2;
                  final width = (c.maxWidth - 8 * (columns - 1)) / columns;
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final item in widget.items)
                        SizedBox(
                          key: ValueKey(item.name),
                          width: width,
                          child: Material(
                            color: item.name == value
                                ? scheme.primaryContainer
                                : scheme.surfaceContainerLow,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: item.name == value
                                  ? BorderSide(color: scheme.primary)
                                  : BorderSide.none,
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Semantics(
                              button: true,
                              selected: item.name == value,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () {
                                  setState(() => open = false);
                                  item.select();
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 7,
                                    horizontal: 6,
                                  ),
                                  child: Row(
                                    children: [
                                      thumbnail(item, 34),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.name,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .labelMedium,
                                            ),
                                            if (item.price != null)
                                              Text(
                                                item.price!,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .labelSmall
                                                    ?.copyWith(
                                                      color: scheme.primary,
                                                    ),
                                              ),
                                          ],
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
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
