import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/ui/record_loading_view.dart';
import '../../../shared/ui/screen_chrome.dart';
import '../../finance/finance.dart';
import '../state/shopping_draft.dart';
import '../state/shopping_lists_controller.dart';
import '../state/shopping_picks_controller.dart';
import 'shopping_editor_actions.dart';
import 'shopping_plan_text.dart';
import 'widgets/shopping_editor_menu.dart';
import 'widgets/shopping_footer.dart';
import 'widgets/shopping_item_row.dart';

/// Карточка закупки: когда, что купить, за сколько купил.
///
/// Каждая правка сразу уходит в хранилище. Новая закупка попадает туда с
/// первой правкой: открыть и закрыть — значит ничего не завести.
class ShoppingEditorScreen extends ConsumerStatefulWidget {
  const ShoppingEditorScreen({super.key, this.listId});

  /// Без идентификатора — новая закупка.
  final String? listId;

  @override
  ConsumerState<ShoppingEditorScreen> createState() =>
      _ShoppingEditorScreenState();
}

class _ShoppingEditorScreenState extends ConsumerState<ShoppingEditorScreen> {
  late final ShoppingList _blank = blankShoppingList(DateTime.now());
  late final String _id = widget.listId ?? _blank.id;

  ShoppingList get _list => ref.read(shoppingListByIdProvider(_id)) ?? _blank;

  ShoppingEditorActions get _actions =>
      ShoppingEditorActions(context: context, ref: ref, current: () => _list);

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final loadState =
        widget.listId == null ? null : ref.watch(shoppingListsLoadProvider);
    final stored = ref.watch(shoppingListByIdProvider(_id));
    final loading = recordLoadingView(
      context,
      load: loadState,
      found: stored != null,
    );
    if (loading != null) return loading;
    final list = stored ?? _blank;
    // Полка закрыта, а выбор на ней ждёт: его держит карточка.
    final picked = ref.watch(shoppingPicksProvider(_id)).length;
    final currency = ref.watch(financeCurrencyProvider);
    final priceCurrency = list.currencyCode ?? currency;
    final actions = _actions;
    const cardContentInset = EdgeInsets.symmetric(horizontal: 8);
    return Scaffold(
      body: WarmGradientBackground(
        child: Column(
          children: [
            MainPageHeader(
              center: NotebookHeaderTitle(
                title: Text(
                  stored == null
                      ? strings.addShopping
                      : shoppingTitle(strings, list),
                ),
                live: stored == null ? null : Text(strings.shoppingSaved),
              ),
              backLocation: '/shopping',
              actions: [
                ShoppingEditorMenu(
                  list: list,
                  onDateChanged: actions.setDate,
                  onPickDate: actions.pickDate,
                  onPickTime: actions.pickTime,
                  onClearTime: actions.clearTime,
                  onAddReceipt: actions.attachReceipt,
                  onRemoveReceipt: actions.detachReceipt,
                  onRename: stored == null ? null : actions.rename,
                  onDelete: stored == null ? null : actions.delete,
                ),
              ],
            ),
            Expanded(
              child: ListView(
                key: const ValueKey('shopping_editor_scroll'),
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                children: [
                  SheetLanding(
                      child: Card(
                    key: const ValueKey('shopping_items_card'),
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: cardContentInset,
                            child: Text(
                              list.isConfirmed
                                  ? strings.shoppingGoodsTitle
                                  : strings.shoppingDraftTitle,
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: cardContentInset,
                            child: FilledButton.icon(
                              key: const ValueKey('shopping_open_shelf'),
                              onPressed: actions.openShelf,
                              icon: const Icon(AppIcons.add),
                              label: Text(strings.shoppingPickGoods(picked)),
                            ),
                          ),
                          if (list.items.isNotEmpty) const SizedBox(height: 12),
                          for (final (index, item) in list.items.indexed) ...[
                            if (index > 0) const SizedBox(height: 2),
                            ShoppingItemRow(
                              key: ValueKey(item.id),
                              item: item,
                              shaded: index.isEven,
                              currencyCode: priceCurrency,
                              onChanged: (update) =>
                                  actions.updateItem(item.id, update),
                              onRemove: () {
                                PressFeedbackScope.of(context)
                                    ?.press(PressFeel.discard);
                                return actions.remove(item.id);
                              },
                              onEdit: () => actions.editItem(item),
                              removeTooltip: strings.shoppingRemoveItem,
                            ),
                          ],
                        ],
                      ),
                    ),
                  )),
                ],
              ),
            ),
            ShoppingFooter(
              list: list,
              currencyCode: currency,
              onConfirm: actions.confirm,
              onReopen: actions.reopen,
            ),
          ],
        ),
      ),
    );
  }
}
