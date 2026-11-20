import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

/// Низ закупки: «Подтвердить покупку», а у подтверждённой — «Вернуть в
/// работу».
///
/// Пока не вписано ни одной цены, подтверждать нечего, и кнопки нет вовсе:
/// серая неактивная только сбивала, когда список ещё составляют дома
/// (решение владельца 20 ноября 2026). С первой ценой она плавно выезжает.
class ShoppingFooter extends StatelessWidget {
  const ShoppingFooter({
    super.key,
    required this.list,
    required this.onConfirm,
    required this.onReopen,
  });

  final ShoppingList list;
  final VoidCallback onConfirm;
  final VoidCallback onReopen;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final Widget button;
    if (list.isConfirmed) {
      button = OutlinedButton.icon(
        key: const ValueKey('shopping_reopen'),
        onPressed: onReopen,
        icon: const Icon(Icons.undo_rounded),
        label: Text(strings.shoppingReopen),
      );
    } else if (canConfirmShopping(list)) {
      button = FilledButton.icon(
        key: const ValueKey('shopping_confirm'),
        onPressed: onConfirm,
        icon: const Icon(Icons.check_rounded),
        label: Text(strings.shoppingConfirm),
      );
    } else {
      button = const SizedBox.shrink();
    }
    final shown = button is! SizedBox;

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: Alignment.bottomCenter,
      child: !shown
          ? const SizedBox(width: double.infinity)
          : SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: button,
              ),
            ),
    );
  }
}
