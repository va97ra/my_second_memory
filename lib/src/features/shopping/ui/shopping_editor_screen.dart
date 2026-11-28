import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/ui/screen_chrome.dart';
import '../../finance/finance.dart';
import '../state/shopping_draft.dart';
import '../state/shopping_hidden_templates_controller.dart';
import '../state/shopping_lists_controller.dart';
import '../state/shopping_selectors.dart';
import 'shopping_editor_actions.dart';
import 'shopping_plan_text.dart';
import 'widgets/shopping_add_panel.dart';
import 'widgets/shopping_catalog_sections.dart';
import 'widgets/shopping_editor_menu.dart';
import 'widgets/shopping_footer.dart';
import 'widgets/shopping_item_row.dart';
import 'widgets/shopping_plan_bar.dart';
import 'widgets/shopping_total_card.dart';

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
    final loadState =
        widget.listId == null ? null : ref.watch(shoppingListsLoadProvider);
    if (loadState != null && loadState.isLoading) {
      return const Scaffold(
        body: WarmGradientBackground(
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    if (loadState != null && loadState.hasError) {
      return Scaffold(
        body: WarmGradientBackground(
          child: Center(child: Text(strings.loadFailed)),
        ),
      );
    }
    final stored = ref.watch(shoppingListByIdProvider(_id));
    final list = stored ?? _blank;
    final catalog = ref.watch(shoppingCatalogProvider);
    final hidden = ref.watch(shoppingHiddenTemplateKeysProvider);
    final currency = ref.watch(financeCurrencyProvider);
    final inList = shoppingNamesIn(list);
    final starter = [
      for (final section in strings.shoppingStarterCatalog) ...section.items,
    ];

    final mark = currencyMark(list.currencyCode ?? currency);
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                details: stored == null
                    ? null
                    : Text(
                        strings.shoppingSaved,
                        style: TextStyle(
                          color: AppPalette.success,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
              backLocation: '/shopping',
              trailing: [
                if (stored != null)
                  ShoppingEditorMenu(
                    onRename: _actions.rename,
                    onDelete: _actions.delete,
                  ),
              ],
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                children: [
                  ShoppingPlanBar(list: list, onChanged: _actions.save),
                  const SizedBox(height: 10),
                  ShoppingAddPanel(
                    sections: shoppingCatalogSections(
                      strings,
                      catalog: catalog,
                      now: DateTime.now(),
                      hidden: hidden,
                    ),
                    isChecked: (name) => inList.contains(shoppingNameKey(name)),
                    onToggle: _actions.toggleNamed,
                    suggest: (query) => catalog.suggest(
                      query,
                      starter: starter,
                      excluding: {...inList, ...hidden},
                    ),
                    onAdd: _actions.addTyped,
                    onRemoveTemplate: _actions.removeTemplate,
                  ),
                  if (list.items.isNotEmpty) ...[
                    // Закупка — на карточках страницы, как финансы: в тёмной
                    // теме они тёмные, в светлой светлые.
                    Card(
                      margin: const EdgeInsets.only(top: 10),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 6,
                        ),
                        child: Column(
                          children: [
                            for (final item in list.items)
                              ShoppingItemRow(
                                key: ValueKey(item.id),
                                item: item,
                                currencyMark: mark,
                                onChanged: (edited) =>
                                    _actions.save(_list.withItem(edited)),
                                onRemove: () =>
                                    _actions.save(_list.withoutItem(item.id)),
                                onEdit: () => _actions.editItem(item),
                                removeTooltip: strings.shoppingRemoveItem,
                              ),
                          ],
                        ),
                      ),
                    ),
                    ShoppingTotalCard(list: list, currencyCode: currency),
                  ],
                ],
              ),
            ),
            ShoppingFooter(
              list: list,
              onConfirm: _actions.confirm,
              onReopen: _actions.reopen,
            ),
          ],
        ),
      ),
    );
  }
}
