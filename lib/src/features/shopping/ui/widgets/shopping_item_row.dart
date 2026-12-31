import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import 'shopping_item_fields.dart';

/// Товар в закупке: название и отметка покупки над полями расчёта.
///
/// Долгое нажатие на название открывает правку строки, смахивание убирает
/// её из списка.
class ShoppingItemRow extends StatelessWidget {
  const ShoppingItemRow({
    super.key,
    required this.item,
    required this.shaded,
    required this.currencyCode,
    required this.onChanged,
    required this.onRemove,
    required this.onEdit,
    required this.removeTooltip,
  });

  final ShoppingItem item;
  final bool shaded;
  final String currencyCode;
  final ValueChanged<ShoppingItem Function(ShoppingItem)> onChanged;
  final Future<bool> Function() onRemove;
  final VoidCallback onEdit;

  /// Подпись корзины: «Убрать из списка».
  final String removeTooltip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final rowColor = colors.brightness == Brightness.dark
        ? Color.alphaBlend(Colors.black.withValues(alpha: 0.12), colors.surface)
        : Color.alphaBlend(Colors.white.withValues(alpha: 0.7), colors.surface);
    final backgroundColor = shaded
        ? Color.alphaBlend(colors.onSurface.withValues(alpha: 0.12), rowColor)
        : rowColor;

    return Dismissible(
      key: ValueKey('shopping_row_${item.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => onRemove(),
      background: Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsetsDirectional.only(end: 16),
        child: Icon(Icons.delete_outline_rounded, color: colors.error),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Checkbox(
                    key: ValueKey('shopping_bought_${item.id}'),
                    value: item.bought,
                    onChanged: (value) {
                      PressFeedbackScope.of(context)?.press(
                        value ?? false ? PressFeel.done : PressFeel.soft,
                      );
                      onChanged((current) =>
                          current.copyWith(bought: !current.bought));
                    },
                  ),
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onLongPress: onEdit,
                      child: Text(
                        item.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    key: ValueKey('shopping_remove_${item.id}'),
                    tooltip: removeTooltip,
                    onPressed: onRemove,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 20,
                      color: colors.onSurfaceVariant,
                    ),
                    style: notebookIconButtonStyle(),
                  ),
                ],
              ),
              ShoppingItemFields(
                item: item,
                currencyCode: currencyCode,
                onChanged: onChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
