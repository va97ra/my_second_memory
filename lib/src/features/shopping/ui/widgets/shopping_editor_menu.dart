import 'dart:math' as math;

import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import '../shopping_plan_text.dart';
import 'shopping_date_menu_entry.dart';
import 'shopping_menu_value_label.dart';
import 'shopping_receipt_menu_entry.dart';

/// Меню закупки. Планирование доступно и в черновике.
class ShoppingEditorMenu extends StatefulWidget {
  const ShoppingEditorMenu({
    super.key,
    required this.list,
    required this.onDateChanged,
    required this.onPickDate,
    required this.onPickTime,
    required this.onClearTime,
    required this.onAddReceipt,
    required this.onRemoveReceipt,
    this.onRename,
    this.onDelete,
  });

  final ShoppingList list;
  final ValueChanged<DateTime?> onDateChanged;
  final VoidCallback onPickDate;
  final VoidCallback onPickTime;
  final VoidCallback onClearTime;
  final VoidCallback onAddReceipt;
  final VoidCallback onRemoveReceipt;
  final VoidCallback? onRename;
  final VoidCallback? onDelete;

  @override
  State<ShoppingEditorMenu> createState() => _ShoppingEditorMenuState();
}

class _ShoppingEditorMenuState extends State<ShoppingEditorMenu> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final width = math.min(264.0, MediaQuery.sizeOf(context).width - 16);
    final timeText = shoppingTimeText(widget.list) ?? strings.shoppingNoTime;
    final labelWidth = width - 92;

    return MenuAnchor(
      childFocusNode: _focus,
      style: MenuStyle(
        alignment: AlignmentDirectional.bottomEnd,
        minimumSize: WidgetStatePropertyAll(Size(width, 0)),
        maximumSize: WidgetStatePropertyAll(Size(width, double.infinity)),
      ),
      menuChildren: [
        ShoppingDateMenuEntry(
          day: widget.list.plannedOn,
          labelWidth: labelWidth,
          onChanged: widget.onDateChanged,
          onPick: widget.onPickDate,
        ),
        SubmenuButton(
          key: const ValueKey('shopping_time'),
          leadingIcon: const Icon(Icons.schedule_rounded),
          menuChildren: [
            MenuItemButton(
              onPressed: widget.onPickTime,
              child: Text(strings.shoppingPickTime),
            ),
            MenuItemButton(
              onPressed: widget.onClearTime,
              child: Text(strings.shoppingNoTime),
            ),
          ],
          child: ShoppingMenuValueLabel(
            label: strings.shoppingTimeLabel,
            value: timeText,
            width: labelWidth,
          ),
        ),
        ShoppingReceiptMenuEntry(
          receipt: widget.list.receipt,
          labelWidth: labelWidth,
          onAdd: widget.onAddReceipt,
          onRemove: widget.onRemoveReceipt,
        ),
        if (widget.onRename != null || widget.onDelete != null)
          const Divider(indent: 8, endIndent: 8),
        if (widget.onRename case final rename?)
          MenuItemButton(
            key: const ValueKey('shopping_rename'),
            onPressed: rename,
            leadingIcon: const Icon(Icons.edit_rounded),
            child: Text(strings.shoppingRename),
          ),
        if (widget.onDelete case final delete?)
          MenuItemButton(
            key: const ValueKey('shopping_delete'),
            onPressed: delete,
            leadingIcon: const Icon(Icons.delete_outline_rounded),
            style: MenuItemButton.styleFrom(
                foregroundColor: theme.colorScheme.error),
            child: Text(strings.shoppingDelete),
          ),
      ],
      builder: (context, controller, child) => IconButton(
        key: const ValueKey('shopping_menu'),
        focusNode: _focus,
        tooltip: strings.shoppingEditorMenu,
        style: notebookIconButtonStyle(),
        icon: const Icon(Icons.more_vert_rounded),
        onPressed: () {
          if (controller.isOpen) {
            controller.close();
          } else {
            controller.open();
          }
        },
      ),
    );
  }
}
