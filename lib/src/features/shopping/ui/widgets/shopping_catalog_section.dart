import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// Раздел каталога одной рамкой: заголовок раскрывает список его товаров.
///
/// Свёрнутый раздел занимает одну строку — каталог не расползается по
/// экрану кнопками (решение владельца 20 ноября 2026). Нажатие на товар
/// добавляет его в закупку.
class ShoppingCatalogSection extends StatefulWidget {
  const ShoppingCatalogSection({
    super.key,
    required this.title,
    required this.items,
    required this.onPick,
    this.initiallyOpen = false,
  });

  final String title;
  final List<String> items;
  final ValueChanged<String> onPick;
  final bool initiallyOpen;

  @override
  State<ShoppingCatalogSection> createState() => _ShoppingCatalogSectionState();
}

class _ShoppingCatalogSectionState extends State<ShoppingCatalogSection> {
  late bool _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final radius = BorderRadius.circular(8);

    return Container(
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: colors.primary.withValues(alpha: 0.6)),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NotebookPressable(
              key: ValueKey('shopping_section_${widget.title}'),
              onTap: () => setState(() => _open = !_open),
              borderRadius: BorderRadius.zero,
              child: SizedBox(
                height: 48,
                child: Row(
                  children: [
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      '${widget.items.length}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 4),
                    AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: Icon(Icons.expand_more_rounded,
                          color: colors.primary),
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: !_open
                  ? const SizedBox(width: double.infinity)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final name in widget.items) ...[
                          Divider(height: 1, color: colors.outlineVariant),
                          NotebookPressable(
                            key: ValueKey('shopping_chip_$name'),
                            onTap: () => widget.onPick(name),
                            borderRadius: BorderRadius.zero,
                            child: SizedBox(
                              height: 44,
                              child: Row(
                                children: [
                                  const SizedBox(width: 12),
                                  Icon(Icons.add_rounded,
                                      size: 18, color: colors.primary),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(color: colors.onSurface),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
