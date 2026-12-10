import 'package:ez_core/ez_core.dart';
import 'package:flutter/material.dart';

import '../shopping_plan_text.dart';
import 'shopping_menu_value_label.dart';

/// День закупки в её меню: сегодня, завтра, другой день или без даты.
class ShoppingDateMenuEntry extends StatelessWidget {
  const ShoppingDateMenuEntry({
    super.key,
    required this.day,
    required this.labelWidth,
    required this.onChanged,
    required this.onPick,
  });

  final DateTime? day;
  final double labelWidth;
  final ValueChanged<DateTime?> onChanged;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final now = DateTime.now();
    final today = DateUtils.dateOnly(now);
    final day = this.day;
    final dayText = day == null
        ? strings.shoppingNoDate
        : shoppingDayText(
            strings,
            Localizations.localeOf(context).languageCode,
            day,
            today: now,
          );
    return SubmenuButton(
      key: const ValueKey('shopping_day'),
      leadingIcon: const Icon(Icons.event_rounded),
      menuChildren: [
        MenuItemButton(
          onPressed: () => onChanged(today),
          child: Text(strings.today),
        ),
        MenuItemButton(
          onPressed: () => onChanged(DateUtils.addDaysToDate(today, 1)),
          child: Text(strings.shoppingTomorrow),
        ),
        MenuItemButton(
          onPressed: onPick,
          child: Text(strings.shoppingPickDate),
        ),
        MenuItemButton(
          onPressed: () => onChanged(null),
          child: Text(strings.shoppingNoDate),
        ),
      ],
      child: ShoppingMenuValueLabel(
        label: strings.shoppingDateLabel,
        value: dayText,
        width: labelWidth,
      ),
    );
  }
}
