import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/memory_card/memory_item_presentation.dart';
import '../../../shopping/shopping.dart';
import 'day_timeline_geometry.dart';

/// Закупка на шкале дня: полоса цвета покупок сбоку, название и что купить.
///
/// Календарь закупку только показывает; нажатие открывает её карточку во
/// вкладке «Покупки».
class DayTimelineShoppingBody extends StatelessWidget {
  const DayTimelineShoppingBody({
    super.key,
    required this.list,
    required this.height,
  });

  static const _stripWidth = 6.0;

  final ShoppingList list;
  final double height;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final short = height < dayTimelineHourHeight / 2;
    final accent = list.isConfirmed
        ? memoryDoneColor
        : AppThemeColors.of(context)[AppColorRole.purchase];
    final title = theme.textTheme.bodySmall?.copyWith(
      color: list.isConfirmed
          ? theme.colorScheme.onSurfaceVariant
          : theme.colorScheme.onSurface,
      fontSize: short ? 11 : null,
      fontWeight: FontWeight.w800,
      height: 1.2,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ColoredBox(
          color: accent,
          child: const SizedBox(width: _stripWidth),
        ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.fromLTRB(7, short ? 1 : 5, 7, 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        shoppingTitle(strings, list),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: title,
                      ),
                    ),
                    Icon(Icons.shopping_cart_rounded, size: 14, color: accent),
                  ],
                ),
                if (!short)
                  Flexible(
                    child: Text(
                      '${strings.shoppingItemCount(list.items.length)}: '
                      '${[
                        for (final item in list.items) item.name
                      ].join(', ')}',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
