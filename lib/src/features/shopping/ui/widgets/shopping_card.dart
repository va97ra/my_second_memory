import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/ui/save_feedback.dart';

import '../../../../navigation/page_navigation.dart';
import '../../../../shared/ui/memory_card/memory_item_presentation.dart';
import '../../../../shared/ui/memory_card/sticker_paper.dart';
import '../../../../shared/ui/memory_card/sticker_strip.dart';
import '../../state/shopping_lists_controller.dart';
import '../shopping_plan_text.dart';
import 'shopping_card_body.dart';
import 'shopping_delete_dialog.dart';

/// Карточка закупки на той же бумаге, что аккаунты и записки: когда, что
/// и сколько уже куплено. Нажатие открывает закупку целиком.
///
/// Получает идентификатор и читает закупку сама.
class ShoppingCard extends ConsumerWidget {
  const ShoppingCard({super.key, required this.listId});

  static const _bodyLines = 5;
  static const _lineHeight = 22.0;
  static const _inset = 10.0;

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
    final accent = list.isConfirmed
        ? memoryDoneColor
        : AppThemeColors.of(context)[AppColorRole.purchase];

    return GestureDetector(
      // Долгое нажатие — удалить закупку, не открывая её.
      onLongPress: () => _delete(context, ref, list),
      child: PressPulse(
        child: StickerPaper(
          id: ('shopping', list.id),
          accent: accent,
          done: list.isConfirmed,
          strip: StickerStrip(
            accent: accent,
            label:
                shoppingPlanText(strings, locale, list, today: DateTime.now()),
          ),
          child: NotebookPressable(
            key: ValueKey('shopping_card_${list.id}'),
            onTap: () => _open(context, list.id),
            borderRadius: BorderRadius.zero,
            pulse: false,
            feel: PressFeel.card,
            child: Padding(
              padding: const EdgeInsets.all(_inset),
              child: ShoppingCardBody(list: list, accent: accent),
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
    if (!await confirmShoppingDelete(context, list) || !context.mounted) return;
    PressFeedbackScope.of(context)?.press(PressFeel.discard);
    await saveWithFeedback(context,
        ref.read(shoppingListsControllerProvider.notifier).delete(list.id));
  }

  Future<void> _open(BuildContext context, String id) =>
      context.openPage('/shopping/item/${Uri.encodeComponent(id)}');
}
