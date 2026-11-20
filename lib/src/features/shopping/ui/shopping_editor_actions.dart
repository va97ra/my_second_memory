import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../navigation/page_turn_navigation.dart';
import '../../finance/finance.dart';
import '../state/shopping_draft.dart';
import '../state/shopping_lists_controller.dart';
import '../state/shopping_selectors.dart';
import '../state/shopping_hidden_templates_controller.dart';
import 'widgets/shopping_catalog_sections.dart';
import 'widgets/shopping_delete_dialog.dart';
import 'widgets/shopping_item_dialog.dart';
import 'widgets/shopping_rename_dialog.dart';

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
  Future<void> addTyped(String text, [String? section]) async {
    final lines = parseShoppingInput(text);
    // Вписанное руками снова возвращает убранную заготовку: человек явно
    // хочет её видеть.
    if (section != null) {
      final hidden =
          ref.read(shoppingHiddenTemplatesControllerProvider.notifier);
      for (final line in lines) {
        await hidden.unhide(line.name);
      }
    }
    final items = shoppingItemsFrom(
      lines,
      catalog: ref.read(shoppingCatalogProvider),
      now: DateTime.now(),
      section: section,
    );
    if (items.isEmpty) return;
    await save(current().withItemsAdded(items));
  }

  /// Галочка у заготовки: поставил — товар в закупке, снял — убран.
  Future<void> toggleNamed(String name, bool checked, String section) {
    // «Часто берёшь» раздела не задаёт: у товара там раздел уже свой.
    if (checked) {
      return addTyped(
        name,
        section == shoppingFrequentSectionId ? null : section,
      );
    }
    final key = shoppingNameKey(name);
    final list = current();
    return save(list.copyWith(items: [
      for (final item in list.items)
        if (shoppingNameKey(item.name) != key) item,
    ]));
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

  Future<void> rename() async {
    final title = await showDialog<String>(
      context: context,
      builder: (context) => ShoppingRenameDialog(title: current().title),
    );
    if (title == null) return;
    await save(current().copyWith(title: title));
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

  Future<void> delete() async {
    final list = current();
    if (!await confirmShoppingDelete(context, list)) return;
    await _controller.delete(list.id);
    if (context.mounted) await context.pageTurnPop();
  }

  /// Долгое нажатие на заготовку: убрать её из разделов на всех устройствах.
  Future<void> removeTemplate(String name) async {
    if (!await confirmTemplateRemoval(context, name)) return;
    await ref
        .read(shoppingHiddenTemplatesControllerProvider.notifier)
        .hide(name);
  }
}
