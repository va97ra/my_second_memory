import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

/// Спрашивает, удалить ли закупку. Удаление разъезжается по всем устройствам
/// и уносит расход подтверждённой, поэтому корзина спрашивает — тем же
/// диалогом, что и аккаунты.
Future<bool> confirmShoppingDelete(
  BuildContext context,
  ShoppingList list,
) async {
  final strings = AppStrings.of(context);
  return await showDialog<bool>(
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
              key: const ValueKey('shopping_delete_confirm'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(strings.delete),
            ),
          ],
        ),
      ) ??
      false;
}

/// Спрашивает, убрать ли заготовку из разделов.
Future<bool> confirmTemplateRemoval(BuildContext context, String name) async {
  final strings = AppStrings.of(context);
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(strings.shoppingRemoveTemplateQuestion(name)),
          content: Text(strings.shoppingRemoveTemplateNote),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(strings.cancel),
            ),
            FilledButton(
              key: const ValueKey('shopping_template_remove_confirm'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(strings.delete),
            ),
          ],
        ),
      ) ??
      false;
}
