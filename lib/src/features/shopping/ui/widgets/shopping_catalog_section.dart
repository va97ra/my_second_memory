import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// Раздел заготовок рамкой: заголовок раскрывает список его товаров.
///
/// Свёрнутый раздел занимает одну строку, чтобы заготовки не забирали
/// место (решение владельца 20 ноября 2026). У товара галочка: поставил —
/// он в закупке, снял — убран.
class ShoppingCatalogSection extends StatefulWidget {
  const ShoppingCatalogSection({
    super.key,
    required this.title,
    required this.items,
    required this.isChecked,
    required this.onToggle,
    required this.onRemove,
  });

  final String title;
  final List<String> items;
  final bool Function(String name) isChecked;
  final void Function(String name, bool checked) onToggle;

  /// Долгое нажатие: убрать заготовку из разделов.
  final ValueChanged<String> onRemove;

  @override
  State<ShoppingCatalogSection> createState() => _ShoppingCatalogSectionState();
}

class _ShoppingCatalogSectionState extends State<ShoppingCatalogSection> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final radius = BorderRadius.circular(8);
    final checkedCount = widget.items.where(widget.isChecked).length;

    return Container(
      margin: const EdgeInsets.only(top: 6),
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
                height: 46,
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
                    if (checkedCount > 0)
                      Text(
                        '✓ $checkedCount',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    const SizedBox(width: 6),
                    AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: Icon(
                        Icons.expand_more_rounded,
                        color: colors.primary,
                      ),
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
                        for (final name in widget.items)
                          _row(context, name, widget.isChecked(name)),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String name, bool checked) {
    final theme = Theme.of(context);
    return GestureDetector(
      onLongPress: () => widget.onRemove(name),
      child: NotebookPressable(
        key: ValueKey('shopping_chip_$name'),
        onTap: () => widget.onToggle(name, !checked),
        borderRadius: BorderRadius.zero,
        child: Container(
          height: 44,
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
          ),
          child: Row(
            children: [
              const SizedBox(width: 4),
              IgnorePointer(
                child: Checkbox(value: checked, onChanged: (_) {}),
              ),
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface,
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
