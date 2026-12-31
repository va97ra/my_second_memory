import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../navigation/page_navigation.dart';
import '../../../../shared/ui/memory_card/memory_item_presentation.dart';
import '../../../shopping/shopping.dart';

/// Закупки дня без времени — строкой над шкалой: на шкале им места нет, а
/// пропасть с экрана дня они не должны.
class DayShoppingStrip extends ConsumerWidget {
  const DayShoppingStrip({super.key, required this.listIds});

  final List<String> listIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final id in listIds)
            if (ref.watch(shoppingListByIdProvider(id)) case final list?)
              KeycapChip(
                key: ValueKey('day_shopping_$id'),
                icon: Icon(
                  Icons.shopping_cart_rounded,
                  size: 18,
                  color: list.isConfirmed
                      ? memoryDoneColor
                      : AppThemeColors.of(context)[AppColorRole.purchase],
                ),
                label: shoppingTitle(strings, list),
                detail: strings.shoppingItemCount(list.items.length),
                onTap: () => context.openPage(
                  '/shopping/item/${Uri.encodeComponent(id)}',
                ),
              ),
        ],
      ),
    );
  }
}
