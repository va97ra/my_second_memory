import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/ui/save_feedback.dart';

import '../../../navigation/page_navigation.dart';
import '../../finance/finance.dart';
import '../state/shopping_draft.dart';
import '../state/shopping_lists_controller.dart';
import '../state/shopping_hidden_templates_controller.dart';
import '../state/shopping_picks_controller.dart';
import '../state/shopping_selectors.dart';
import 'widgets/shopping_delete_dialog.dart';
import 'widgets/shopping_item_dialog.dart';
import 'widgets/shopping_rename_dialog.dart';
import 'widgets/shopping_shelf.dart';

/// Что делает карточка закупки по нажатию: записать правку, открыть полку,
/// подтвердить, удалить. Каждое действие берёт закупку такой,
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

  Future<void> _edit(ShoppingList Function(ShoppingList) change) async {
    await saveWithFeedback(context, _controller.edit(current(), change));
  }

  Future<bool> remove(String id) => saveWithFeedback(
      context, _controller.edit(current(), (list) => list.withoutItem(id)));

  Future<void> updateItem(
    String id,
    ShoppingItem Function(ShoppingItem) update,
  ) async {
    await saveWithFeedback(
        context, _controller.updateItem(current().id, id, update));
  }

  /// Полка товаров поверх закупки.
  Future<void> openShelf() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        constraints: const BoxConstraints(maxWidth: 640),
        builder: (_) => FractionallySizedBox(
          heightFactor: 0.94,
          child: ShoppingShelf(
            listId: current().id,
            onPut: _putPicks,
            onRemoveTemplate: _removeTemplate,
          ),
        ),
      );

  /// Всё выбранное на полке ложится в закупку одним разом.
  Future<void> _putPicks() async {
    final provider = shoppingPicksProvider(current().id);
    final picks = ref.read(provider);
    if (picks.isEmpty) return;
    // Вписанное руками снова возвращает убранную заготовку: человек явно
    // хочет её видеть.
    final hidden = ref.read(shoppingHiddenTemplatesControllerProvider.notifier);
    for (final pick in picks) {
      if (pick.section != null) await hidden.unhide(pick.name);
    }
    if (!context.mounted) return;
    final items = shoppingItemsFrom(
      picks,
      catalog: ref.read(shoppingCatalogProvider),
      now: DateTime.now(),
    );
    await _controller.edit(current(), (list) => list.withItemsAdded(items));
    if (context.mounted) ref.read(provider.notifier).clear();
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
      await remove(item.id);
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
    await _edit((list) => list.copyWith(title: title));
  }

  Future<void> setDate(DateTime? day) async {
    final list = current();
    if (list.plannedOn == day) return;
    await _edit((latest) =>
        latest.copyWith(plannedOn: day, clearPlannedOn: day == null));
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
    await _edit((latest) => latest.copyWith(clearTime: true).copyWith(
          startMinutes: startMinutes,
          endMinutes: endMinutes != null && endMinutes > startMinutes
              ? endMinutes
              : null,
        ));
  }

  Future<void> clearTime() async {
    final list = current();
    if (list.startMinutes != null) {
      await _edit((latest) => latest.copyWith(clearTime: true));
    }
  }

  Future<void> confirm() async {
    final strings = AppStrings.of(context);
    final currency = ref.read(financeCurrencyProvider.notifier);
    if (!await saveWithFeedback(context, currency.load())) return;
    if (!context.mounted) return;
    await saveWithFeedback(
        context,
        _controller.confirm(
          current().id,
          category: strings.defaultExpenseCategories.first,
          currencyCode: ref.read(financeCurrencyProvider),
        ));
  }

  Future<void> reopen() async {
    await saveWithFeedback(context, _controller.reopen(current().id));
  }

  /// Снимок QR кассового чека: закупка подтверждается на сумму чека.
  Future<void> attachReceipt() async {
    final strings = AppStrings.of(context);
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) {
      if (!messenger.mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text)));
    }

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
            strings.money(receipt.amount, FinanceReceipt.currencyCode)));
  }

  Future<void> detachReceipt() async {
    await saveWithFeedback(context, _controller.detachReceipt(current().id));
  }

  Future<void> delete() async {
    final list = current();
    if (!await confirmShoppingDelete(context, list) || !context.mounted) return;
    PressFeedbackScope.of(context)?.press(PressFeel.discard);
    if (!await saveWithFeedback(context, _controller.delete(list.id))) return;
    if (context.mounted && ModalRoute.of(context)?.isCurrent == true) {
      await context.closePage();
    }
  }

  /// Долгое нажатие на заготовку: убрать её из разделов на всех устройствах.
  Future<void> _removeTemplate(String name) async {
    if (!await confirmTemplateRemoval(context, name) || !context.mounted) {
      return;
    }
    await saveWithFeedback(
        context,
        ref
            .read(shoppingHiddenTemplatesControllerProvider.notifier)
            .hide(name));
  }
}
