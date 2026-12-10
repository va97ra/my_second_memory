import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import 'shopping_menu_value_label.dart';

/// Чек в меню закупки: «Добавить чек», а у приложенного — его сумма и
/// подменю «Другой чек» / «Убрать чек».
class ShoppingReceiptMenuEntry extends StatelessWidget {
  const ShoppingReceiptMenuEntry({
    super.key,
    required this.receipt,
    required this.labelWidth,
    required this.onAdd,
    required this.onRemove,
  });

  final ShoppingReceipt? receipt;
  final double labelWidth;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final receipt = this.receipt;
    if (receipt == null) {
      return MenuItemButton(
        key: const ValueKey('shopping_receipt_add'),
        onPressed: onAdd,
        leadingIcon: const Icon(Icons.qr_code_scanner_rounded),
        child: Text(strings.shoppingReceiptAdd),
      );
    }
    return SubmenuButton(
      key: const ValueKey('shopping_receipt'),
      leadingIcon: const Icon(Icons.receipt_long_rounded),
      menuChildren: [
        MenuItemButton(
          onPressed: onAdd,
          child: Text(strings.shoppingReceiptReplace),
        ),
        MenuItemButton(
          key: const ValueKey('shopping_receipt_remove'),
          onPressed: onRemove,
          child: Text(strings.shoppingReceiptRemove),
        ),
      ],
      child: ShoppingMenuValueLabel(
        label: strings.shoppingReceipt,
        value: formatMoneyWithMark(receipt.amount, FinanceReceipt.currencyCode),
        width: labelWidth,
      ),
    );
  }
}
