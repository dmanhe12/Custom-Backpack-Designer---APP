import 'package:material_ui/material_ui.dart';

class PackTabs extends StatelessWidget {
  const PackTabs(
    this.labels,
    this.index,
    this.select, {
    this.solid = true,
    super.key,
  });
  final List<String> labels;
  final int index;
  final ValueChanged<int> select;
  final bool solid;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.onSurface.withValues(alpha: .045),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          for (int i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                selected: index == i,
                button: true,
                child: Material(
                  color: index == i
                      ? (solid ? c.primary : c.primary.withValues(alpha: .1))
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => select(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      child: Text(
                        labels[i],
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: index == i
                              ? (solid ? c.onPrimary : c.primary)
                              : c.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class PackNavigation extends StatelessWidget {
  const PackNavigation(this.tab, this.select, {super.key});
  final int tab;
  final ValueChanged<int> select;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    const items = [
      (3, 'Trang chủ', Icons.home_outlined),
      (0, 'Cửa hàng', Icons.storefront_outlined),
      (1, 'Thiết kế', Icons.tune_rounded),
      (2, 'Bộ sưu tập', Icons.bookmark_outline),
      (4, 'Cá nhân', Icons.person_outline),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(
          top: BorderSide(color: c.onSurface.withValues(alpha: .08)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 69,
          child: Row(
            children: [
              for (final item in items)
                Expanded(
                  child: Semantics(
                    selected: item.$1 == tab,
                    button: true,
                    child: InkWell(
                      onTap: () => select(item.$1),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (item.$1 == 1)
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: c.primary,
                                boxShadow: [
                                  BoxShadow(
                                    color: c.primary.withValues(alpha: .22),
                                    blurRadius: 9,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Icon(
                                item.$3,
                                color: c.onPrimary,
                                size: 23,
                              ),
                            )
                          else
                            Icon(
                              item.$3,
                              size: 25,
                              color: item.$1 == tab
                                  ? c.primary
                                  : c.onSurfaceVariant,
                            ),
                          const SizedBox(height: 3),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                item.$2,
                                maxLines: 1,
                                style: TextStyle(
                                  fontWeight: item.$1 == tab
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  fontSize: 11,
                                  color: item.$1 == tab
                                      ? c.primary
                                      : c.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 7),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
