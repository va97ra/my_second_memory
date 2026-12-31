import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

import 'shopping_quantity_stepper.dart';

/// Товар на полке: название и сколько взять.
///
/// Нажатие на название — то же, что «+». Долгое убирает заготовку из каталога.
class ShoppingShelfRow extends StatelessWidget {
  const ShoppingShelfRow({
    super.key,
    required this.name,
    required this.quantity,
    required this.inBasket,
    required this.onMore,
    required this.onLess,
    required this.onRemove,
  });

  final String name;

  /// Сколько выбрано сейчас. `null` — не выбран.
  final String? quantity;

  /// Сколько уже лежит в закупке. `null` — ещё не лежит.
  final String? inBasket;
  final VoidCallback onMore;
  final VoidCallback onLess;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final inBasket = this.inBasket;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: quantity == null
            ? null
            : SectionScope.of(context).color(context).withValues(alpha: 0.12),
        border: const Border(bottom: BorderSide(color: AppPalette.writingLine)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 12, 6),
        child: Row(
          children: [
            Expanded(
              child: GestureDetector(
                onLongPress: onRemove,
                child: NotebookPressable(
                  onTap: onMore,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: colors.onSurface,
                            fontWeight: quantity == null
                                ? FontWeight.w600
                                : FontWeight.w800,
                          ),
                        ),
                        if (inBasket != null)
                          Text(
                            strings.shoppingInBasket(inBasket),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            ShoppingQuantityStepper(
              quantity: quantity,
              onMore: onMore,
              onLess: onLess,
            ),
          ],
        ),
      ),
    );
  }
}
