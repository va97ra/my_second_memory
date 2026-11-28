import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import 'shopping_bound_field.dart';
import 'shopping_item_field_label.dart';
import 'shopping_price_field.dart';
import 'shopping_quantity_field.dart';

/// Количество, цена за единицу и рассчитанная сумма одной строки.
class ShoppingItemFields extends StatelessWidget {
  const ShoppingItemFields({
    super.key,
    required this.item,
    required this.currencyCode,
    required this.onChanged,
    this.showLegacyAmountAction = false,
  });

  final ShoppingItem item;
  final String currencyCode;
  final ValueChanged<ShoppingItem Function(ShoppingItem)> onChanged;
  final bool showLegacyAmountAction;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final total = item.total;
    final quantity = ShoppingQuantityField(item: item, onChanged: onChanged);
    final price = ShoppingPriceField(
      item: item,
      currencyMark: currencyMark(currencyCode),
      onChanged: onChanged,
    );
    final subtotal = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ShoppingItemFieldLabel(strings.shoppingTotalLabel()),
        Container(
          constraints: const BoxConstraints(minHeight: 32),
          alignment: AlignmentDirectional.centerStart,
          padding: ShoppingBoundField.contentPadding,
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.08),
            borderRadius: ShoppingBoundField.borderRadius,
          ),
          child: Text(
            total == null
                ? '—'
                : formatMoneyWithMark(total.toString(), currencyCode),
            key: ValueKey('shopping_item_total_${item.id}'),
            style: theme.textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );

    return LayoutBuilder(builder: (context, constraints) {
      final scaler = MediaQuery.textScalerOf(context);
      final widthPerField = 96 * scaler.scale(12) / 12;
      final columns = ((constraints.maxWidth + 8) / (widthPerField + 8))
          .floor()
          .clamp(1, 3);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (columns == 1) ...[
            quantity,
            const SizedBox(height: 8),
            price,
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(child: quantity),
                const SizedBox(width: 8),
                Expanded(child: price),
                if (columns == 3) ...[
                  const SizedBox(width: 8),
                  Expanded(child: subtotal),
                ],
              ],
            ),
          if (columns < 3) ...[
            const SizedBox(height: 8),
            subtotal,
          ],
          if (showLegacyAmountAction && item.price != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: () =>
                    onChanged((current) => current.copyWith(clearPrice: true)),
                child: Text(strings.shoppingClearReceiptAmount),
              ),
            ),
        ],
      );
    });
  }
}
