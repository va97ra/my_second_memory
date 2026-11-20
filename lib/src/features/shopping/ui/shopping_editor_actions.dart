import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../navigation/page_turn_navigation.dart';
import '../../finance/finance.dart';
import '../state/shopping_draft.dart';
import '../state/shopping_lists_controller.dart';
import '../state/shopping_selectors.dart';
import 'widgets/shopping_item_dialog.dart';

/// Что делает карточка закупки по нажатию: записать правку, добавить
/// набранное, подтвердить, удалить. Каждое действие берёт закупку такой,
/// какая она сейчас в хранилище, — [current], а не снимок со сборки экрана.
class ShoppingEditorActions {
  const ShoppingEditorActions({
    required this.context,
    required this.ref,
    required this.current,
  });

  final BuildContext context;
  final WidgetRef ref;
  final ShoppingList Function() current;

  ShoppingListsController get _controller =>
      ref.read(shoppingListsControllerProvider.notifier);

  Future<void> save(ShoppingList list) => _controller.save(list);

  /// Набранное в поле или выбранное в каталоге: новые строки встают сверху.
  Future<void> addTyped(String text) {
    final items = shoppingItemsFrom(
      parseShoppingInput(text),
      catalog: ref.read(shoppingCatalogProvider),
      now: DateTime.now(),
    );
    if (items.isEmpty) return Future.value();
    return save(current().withItemsAdded(items));
  }

  Future<void> editItem(ShoppingItem item) async {
    final edit = await showDialog<ShoppingItemEdit>(
      context: context,
      builder: (context) => ShoppingItemDialog(item: item),
    );
    if (edit == null) return;
    final list = current();
    await save(
      edit.remove ? list.withoutItem(item.id) : list.withItem(edit.item!),
    );
  }

  Future<void> confirm() async {
    final strings = AppStrings.of(context);
    final currency = ref.read(financeCurrencyProvider.notifier);
    await currency.load();
    await _controller.confirm(
      current().id,
      category: strings.defaultExpenseCategories.first,
      currencyCode: ref.read(financeCurrencyProvider),
    );
  }

  Future<void> reopen() => _controller.reopen(current().id);

  /// Удаление разъезжается по всем устройствам и уносит расход, поэтому
  /// корзина спрашивает — тем же диалогом, что и аккаунты.
  Future<void> delete() async {
    final strings = AppStrings.of(context);
    final list = current();
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(strings.deleteShoppingQuestion),
            content: list.isConfirmed
                ? Text(strings.deleteConfirmedShoppingNote)
                : null,
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(strings.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(strings.delete),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed) return;
    await _controller.delete(list.id);
    if (context.mounted) await context.pageTurnPop();
  }
}
