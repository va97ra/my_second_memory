import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../navigation/page_turn_navigation.dart';
import '../../../../shared/ui/memory_card/memory_item_presentation.dart';
import '../../../../shared/ui/memory_card/sticker_paper.dart';
import '../../../../shared/ui/memory_card/sticker_strip.dart';
import '../../state/shopping_lists_controller.dart';
import '../shopping_plan_text.dart';
import 'shopping_delete_dialog.dart';

/// Карточка закупки на той же бумаге, что аккаунты и записки: когда, что
/// и сколько уже куплено. Нажатие открывает закупку целиком.
///
/// Получает идентификатор и читает закупку сама.
class ShoppingCard extends ConsumerWidget {
  const ShoppingCard({super.key, required this.listId});

  static const _bodyLines = 4;
  static const _lineHeight = 22.0;
  static const _inset = 8.0;

  /// Высота одна на все карточки: ряды сетки ровные.
  static double heightOf(BuildContext context) =>
      StickerPaper.stripHeight +
      _inset * 2 +
      MediaQuery.textScalerOf(context).scale(_lineHeight * _bodyLines);

  final String listId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(shoppingListByIdProvider(listId));
    if (list == null) return const SizedBox.shrink();
    final strings = AppStrings.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final accent = list.isConfirmed
        ? memoryDoneColor
        : AppThemeColors.of(context)[AppColorRole.purchase];
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
    );

    return GestureDetector(
      // Долгое нажатие — удалить закупку, не открывая её.
      onLongPress: () => _delete(context, ref, list),
      child: PressPulse(
        child: StickerPaper(
          accent: accent,
          strip: StickerStrip(
            accent: accent,
            label:
                shoppingPlanText(strings, locale, list, today: DateTime.now()),
            trailingLabel: strings.shoppingItemCount(list.items.length),
          ),
          child: NotebookPressable(
            key: ValueKey('shopping_card_${list.id}'),
            onTap: () => _open(context, list.id),
            borderRadius: BorderRadius.zero,
            pulse: false,
            child: Padding(
              padding: const EdgeInsets.all(_inset),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    shoppingTitle(strings, list),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: list.isConfirmed
                          ? theme.colorScheme.onSurfaceVariant
                          : theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: Text(
                      [for (final item in list.items) item.name].join(', '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: muted,
                    ),
                  ),
                  Text(
                    list.isConfirmed
                        ? strings.shoppingTotalLabel(
                            formatMoneyWithMark(
                              list.spent.toString(),
                              list.spentCurrencyCode ?? '',
                            ),
                          )
                        : strings.shoppingBoughtOf(
                            list.boughtItems.length,
                            list.items.length,
                          ),
                    key: list.isConfirmed
                        ? const ValueKey('shopping_confirmed_card_total')
                        : null,
                    textAlign:
                        list.isConfirmed ? TextAlign.end : TextAlign.start,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: muted?.copyWith(
                      color:
                          list.isConfirmed ? theme.colorScheme.onSurface : null,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    ShoppingList list,
  ) async {
    if (!await confirmShoppingDelete(context, list)) return;
    await ref.read(shoppingListsControllerProvider.notifier).delete(list.id);
  }

  Future<void> _open(BuildContext context, String id) async {
    // Карточка успевает вернуться на место: переворот снимает страницу со снимка.
    await Future<void>.delayed(PressPulse.duration);
    if (!context.mounted) return;
    await context.pageTurnPush('/shopping/item/${Uri.encodeComponent(id)}');
  }
}
