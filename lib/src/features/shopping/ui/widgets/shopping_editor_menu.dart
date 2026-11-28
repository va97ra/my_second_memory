import 'dart:math' as math;

import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import '../shopping_plan_text.dart';

/// Меню закупки. Планирование доступно и в черновике.
class ShoppingEditorMenu extends StatefulWidget {
  const ShoppingEditorMenu({
    super.key,
    required this.list,
    required this.onDateChanged,
    required this.onPickDate,
    required this.onPickTime,
    required this.onClearTime,
    this.onRename,
    this.onDelete,
  });

  final ShoppingList list;
  final ValueChanged<DateTime?> onDateChanged;
  final VoidCallback onPickDate;
  final VoidCallback onPickTime;
  final VoidCallback onClearTime;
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
    final now = DateTime.now();
    final today = DateUtils.dateOnly(now);
    final day = widget.list.plannedOn;
    final dayText = day == null
        ? strings.shoppingNoDate
        : shoppingDayText(
            strings,
            Localizations.localeOf(context).languageCode,
            day,
            today: now,
          );
    final timeText = shoppingTimeText(widget.list) ?? strings.shoppingNoTime;

    Widget scheduleLabel(String label, String value) => SizedBox(
          width: width - 92,
          child: Row(
            children: [
              Expanded(child: Text(label)),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: theme.textTheme.labelMedium,
                ),
              ),
            ],
          ),
        );

    return MenuAnchor(
      childFocusNode: _focus,
      style: MenuStyle(
        alignment: AlignmentDirectional.bottomEnd,
        minimumSize: WidgetStatePropertyAll(Size(width, 0)),
        maximumSize: WidgetStatePropertyAll(Size(width, double.infinity)),
      ),
      menuChildren: [
        SubmenuButton(
          key: const ValueKey('shopping_day'),
          leadingIcon: const Icon(Icons.event_rounded),
          menuChildren: [
            MenuItemButton(
              onPressed: () => widget.onDateChanged(today),
              child: Text(strings.today),
            ),
            MenuItemButton(
              onPressed: () =>
                  widget.onDateChanged(DateUtils.addDaysToDate(today, 1)),
              child: Text(strings.shoppingTomorrow),
            ),
            MenuItemButton(
              onPressed: widget.onPickDate,
              child: Text(strings.shoppingPickDate),
            ),
            MenuItemButton(
              onPressed: () => widget.onDateChanged(null),
              child: Text(strings.shoppingNoDate),
            ),
          ],
          child: scheduleLabel(strings.shoppingDateLabel, dayText),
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
          child: scheduleLabel(strings.shoppingTimeLabel, timeText),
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
