import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/ui/screen_chrome.dart';
import '../../finance/finance.dart';
import '../state/shopping_draft.dart';
import '../state/shopping_lists_controller.dart';
import '../state/shopping_selectors.dart';
import 'shopping_editor_actions.dart';
import 'shopping_plan_text.dart';
import 'widgets/shopping_add_field.dart';
import 'widgets/shopping_bound_field.dart';
import 'widgets/shopping_catalog_list.dart';
import 'widgets/shopping_footer.dart';
import 'widgets/shopping_item_row.dart';
import 'widgets/shopping_plan_bar.dart';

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
    final stored = ref.watch(shoppingListByIdProvider(_id));
    final list = stored ?? _blank;
    final catalog = ref.watch(shoppingCatalogProvider);
    final currency = ref.watch(financeCurrencyProvider);
    final inList = shoppingNamesIn(list);
    final starter = [
      for (final section in strings.shoppingStarterCatalog) ...section.items,
    ];

    return Scaffold(
      body: WarmGradientBackground(
        child: Column(
          children: [
            MainPageHeader(
              title: stored == null
                  ? strings.addShopping
                  : shoppingTitle(strings, list),
              backLocation: '/shopping',
              trailing: [
                if (stored != null)
                  IconButton(
                    key: const ValueKey('shopping_delete'),
                    tooltip: strings.delete,
                    onPressed: _actions.delete,
                    icon: const Icon(Icons.delete_rounded, size: 22),
                    style: notebookIconButtonStyle(),
                  ),
              ],
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                // Закупка — на карточке страницы, как финансы: в тёмной теме
                // она тёмная, в светлой светлая (решение владельца 20 ноября
                // 2026). Бумага с линейкой — для текста, а здесь отмечают.
                child: Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(12, 14, 12, 16),
                    children: [
                      ShoppingPlanBar(list: list, onChanged: _actions.save),
                      const SizedBox(height: 8),
                      ShoppingBoundField(
                        key: const ValueKey('shopping_title'),
                        value: list.title,
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: strings.shoppingTitleHint,
                        ),
                        onChanged: (title) =>
                            _actions.save(_list.copyWith(title: title)),
                      ),
                      const SizedBox(height: 10),
                      ShoppingAddField(
                        suggest: (query) => catalog.suggest(
                          query,
                          starter: starter,
                          excluding: inList,
                        ),
                        onAdd: _actions.addTyped,
                      ),
                      const SizedBox(height: 6),
                      for (final item in list.items)
                        ShoppingItemRow(
                          key: ValueKey(item.id),
                          item: item,
                          onChanged: (edited) =>
                              _actions.save(_list.withItem(edited)),
                          onRemove: () =>
                              _actions.save(_list.withoutItem(item.id)),
                          onEdit: () => _actions.editItem(item),
                        ),
                      if (!list.isConfirmed)
                        ShoppingCatalogList(
                          sections: shoppingCatalogSections(
                            strings,
                            frequent: [
                              for (final entry in catalog.frequent(
                                since: DateTime.now()
                                    .subtract(const Duration(days: 60)),
                                excluding: inList,
                              ))
                                entry.name,
                            ],
                            inList: (name) =>
                                inList.contains(shoppingNameKey(name)),
                          ),
                          onPick: _actions.addTyped,
                        ),
                    ],
                  ),
                ),
              ),
            ),
            ShoppingFooter(
              list: list,
              currencyCode: currency,
              onConfirm: _actions.confirm,
              onReopen: _actions.reopen,
            ),
          ],
        ),
      ),
    );
  }
}
