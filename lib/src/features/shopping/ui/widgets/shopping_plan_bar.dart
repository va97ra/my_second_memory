import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import '../shopping_plan_text.dart';
import 'shopping_plan_button.dart';

/// Когда закупка: две компактные кнопки с выпадающим выбором — день и
/// примерное время. С днём закупка видна в календаре.
class ShoppingPlanBar extends StatelessWidget {
  const ShoppingPlanBar({
    super.key,
    required this.list,
    required this.onChanged,
  });

  final ShoppingList list;
  final ValueChanged<ShoppingList> onChanged;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final now = DateTime.now();
    final day = list.plannedOn;
    final today = DateTime(now.year, now.month, now.day);

    return Row(
      children: [
        Expanded(
          flex: 11,
          child: ShoppingPlanButton<_Day>(
            key: const ValueKey('shopping_day'),
            icon: Icons.event_rounded,
            label: day == null
                ? strings.shoppingNoDate
                : shoppingDayText(strings, locale, day, today: now),
            options: [
              (_Day.today, strings.today),
              (_Day.tomorrow, strings.shoppingTomorrow),
              (_Day.pick, strings.shoppingPickDate),
              (_Day.none, strings.shoppingNoDate),
            ],
            onSelected: (choice) async {
              final picked = switch (choice) {
                _Day.today => today,
                _Day.tomorrow => today.add(const Duration(days: 1)),
                _Day.pick => await showDatePicker(
                    context: context,
                    initialDate: day ?? today,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  ),
                _Day.none => null,
              };
              if (choice == _Day.none) {
                onChanged(list.copyWith(clearPlannedOn: true));
              } else if (picked != null) {
                onChanged(list.copyWith(plannedOn: picked));
              }
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 9,
          child: ShoppingPlanButton<bool>(
            key: const ValueKey('shopping_time'),
            icon: Icons.schedule_rounded,
            label: shoppingTimeText(list) ?? strings.shoppingNoTime,
            options: [
              (true, strings.shoppingPickTime),
              (false, strings.shoppingNoTime),
            ],
            onSelected: (pick) async {
              if (!pick) return onChanged(list.copyWith(clearTime: true));
              final range = await _pickRange(context);
              if (range == null) return;
              onChanged(list
                  .copyWith(
                    clearTime: true,
                  )
                  .copyWith(startMinutes: range.$1, endMinutes: range.$2));
            },
          ),
        ),
      ],
    );
  }

  /// Начало, затем конец. Конец можно не выбирать — тогда только начало.
  Future<(int, int?)?> _pickRange(BuildContext context) async {
    final from = list.startMinutes ?? 9 * 60;
    final start = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: from ~/ 60, minute: from % 60),
    );
    if (start == null || !context.mounted) return null;
    final startMinutes = start.hour * 60 + start.minute;
    final to = list.endMinutes ?? startMinutes + 60;
    final end = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: (to ~/ 60) % 24, minute: to % 60),
    );
    final endMinutes = end == null ? null : end.hour * 60 + end.minute;
    return (
      startMinutes,
      endMinutes != null && endMinutes > startMinutes ? endMinutes : null,
    );
  }
}

enum _Day { today, tomorrow, pick, none }
