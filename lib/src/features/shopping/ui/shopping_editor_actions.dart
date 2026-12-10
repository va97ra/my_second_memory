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

  Future<void> updateItem(
    String id,
    ShoppingItem Function(ShoppingItem) update,
  ) =>
      _controller.updateItem(current().id, id, update);

  /// Набранное в поле или выбранное в каталоге: новые строки встают сверху.
  Future<void> addTyped(
    String text, [
    String? section,
    String quantity = '',
  ]) async {
    final parsed = parseShoppingInput(text);
    final trimmedQuantity = quantity.trim();
    final lines = [
      for (final line in parsed)
        if (parsed.length == 1 &&
            line.quantity.isEmpty &&
            trimmedQuantity.isNotEmpty)
          ShoppingInputLine(name: line.name, quantity: trimmedQuantity)
        else
          line,
    ];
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
    final list = current();
    final edit = await showDialog<ShoppingItemEdit>(
      context: context,
      builder: (context) => ShoppingItemDialog(
        item: item,
        currencyCode: list.currencyCode ?? ref.read(financeCurrencyProvider),
      ),
    );
    if (edit == null || !context.mounted) return;
    if (edit.remove) {
      await save(current().withoutItem(item.id));
    } else {
      await updateItem(item.id, (_) => edit.item!);
    }
  }

  Future<void> rename() async {
    final title = await showDialog<String>(
      context: context,
      builder: (context) => ShoppingRenameDialog(title: current().title),
    );
    if (title == null || !context.mounted) return;
    await save(current().copyWith(title: title));
  }

  Future<void> setDate(DateTime? day) async {
    final list = current();
    if (list.plannedOn == day) return;
    await save(list.copyWith(plannedOn: day, clearPlannedOn: day == null));
  }

  Future<void> pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current().plannedOn ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && context.mounted) await setDate(picked);
  }

  Future<void> pickTime() async {
    final list = current();
    final from = list.startMinutes ?? 9 * 60;
    final start = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: from ~/ 60, minute: from % 60),
    );
    if (start == null || !context.mounted) return;
    final startMinutes = start.hour * 60 + start.minute;
    final to = list.endMinutes ?? startMinutes + 60;
    final end = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: (to ~/ 60) % 24, minute: to % 60),
    );
    if (!context.mounted) return;
    final endMinutes = end == null ? null : end.hour * 60 + end.minute;
    await save(current().copyWith(clearTime: true).copyWith(
          startMinutes: startMinutes,
          endMinutes: endMinutes != null && endMinutes > startMinutes
              ? endMinutes
              : null,
        ));
  }

  Future<void> clearTime() async {
    final list = current();
    if (list.startMinutes != null) await save(list.copyWith(clearTime: true));
  }

  Future<void> confirm() async {
    final strings = AppStrings.of(context);
    final currency = ref.read(financeCurrencyProvider.notifier);
    await currency.load();
    if (!context.mounted) return;
    await _controller.confirm(
      current().id,
      category: strings.defaultExpenseCategories.first,
      currencyCode: ref.read(financeCurrencyProvider),
    );
  }

  Future<void> reopen() => _controller.reopen(current().id);

  /// Снимок QR кассового чека: закупка подтверждается на сумму чека.
  Future<void> attachReceipt() async {
    final strings = AppStrings.of(context);
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) => messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));

    final FinanceReceipt? scanned;
    try {
      scanned = await ref.read(financeReceiptCaptureProvider)();
    } on FormatException {
      return say(strings.financeReceiptUnreadable);
    } catch (_) {
      return say(strings.financeReceiptPhotoFailed);
    }
    if (scanned == null || !context.mounted) return;
    final receipt = ShoppingReceipt(
      id: await financeReceiptEntryId(scanned),
      amount: scanned.amount,
      occurredOn: scanned.occurredOn,
    );
    if (!context.mounted) return;
    final ShoppingList? holder;
    try {
      holder = await _controller.attachReceipt(
        current(),
        receipt,
        category: strings.defaultExpenseCategories.first,
      );
    } catch (_) {
      return say(strings.financeReceiptSaveFailed);
    }
    say(holder != null
        ? strings.shoppingReceiptElsewhere
        : strings.shoppingReceiptAttached(
            formatMoneyWithMark(receipt.amount, FinanceReceipt.currencyCode)));
  }

  Future<void> detachReceipt() => _controller.detachReceipt(current().id);

  Future<void> delete() async {
    final list = current();
    if (!await confirmShoppingDelete(context, list) || !context.mounted) return;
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
