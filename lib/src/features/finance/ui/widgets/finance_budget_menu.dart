import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// Меню лимита: изменить и удалить.
class FinanceBudgetMenu extends StatelessWidget {
  const FinanceBudgetMenu({
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return MenuAnchor(
      style: const MenuStyle(alignment: AlignmentDirectional.bottomEnd),
      menuChildren: [
        MenuItemButton(
          key: const ValueKey('finance_budget_edit'),
          onPressed: onEdit,
          leadingIcon: const Icon(Icons.edit_rounded),
          child: Text(strings.budgetEdit),
        ),
        MenuItemButton(
          key: const ValueKey('finance_budget_delete'),
          onPressed: onDelete,
          leadingIcon: const Icon(Icons.delete_outline_rounded),
          style: MenuItemButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          child: Text(strings.budgetDelete),
        ),
      ],
      builder: (context, controller, _) => IconButton(
        key: const ValueKey('finance_budget_menu'),
        tooltip: strings.budgetMenu,
        style: notebookIconButtonStyle(),
        icon: const Icon(Icons.more_vert_rounded),
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }
}
