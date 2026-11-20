import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import 'shopping_price_field.dart';

/// Строка закупки: галочка «купил», что и сколько, графа цены.
///
/// Долгое нажатие на название открывает правку строки, смахивание убирает
/// её из списка.
class ShoppingItemRow extends StatelessWidget {
  const ShoppingItemRow({
    super.key,
    required this.item,
    required this.currencyMark,
    required this.onChanged,
    required this.onRemove,
    required this.onEdit,
    required this.removeTooltip,
  });

  final ShoppingItem item;
  final String currencyMark;
  final ValueChanged<ShoppingItem> onChanged;
  final VoidCallback onRemove;
  final VoidCallback onEdit;

  /// Подпись крестика: «Убрать из списка».
  final String removeTooltip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final quantity = shoppingQuantityLabel(item.quantity);

    return Dismissible(
      key: ValueKey('shopping_row_${item.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onRemove(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: Icon(Icons.delete_rounded, color: theme.colorScheme.error),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Checkbox(
              key: ValueKey('shopping_bought_${item.id}'),
              value: item.bought,
              onChanged: (value) =>
                  onChanged(item.copyWith(bought: value ?? false)),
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
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ),
            if (quantity.isNotEmpty) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  quantity,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
            const SizedBox(width: 8),
            ShoppingPriceField(
              item: item,
              currencyMark: currencyMark,
              onChanged: onChanged,
            ),
            IconButton(
              key: ValueKey('shopping_remove_${item.id}'),
              tooltip: removeTooltip,
              onPressed: onRemove,
              icon: Icon(
                Icons.close_rounded,
                size: 20,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              style: notebookIconButtonStyle(),
            ),
          ],
        ),
      ),
    );
  }
}
