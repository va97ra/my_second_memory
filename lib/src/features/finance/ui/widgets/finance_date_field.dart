import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// День операции: поле рядом с остальными, а не кнопка под ними, — видно, что
/// его меняют, и что день может быть не сегодняшним.
class FinanceDateField extends StatelessWidget {
  const FinanceDateField({
    required this.date,
    required this.onPressed,
    super.key,
  });

  final DateTime date;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return NotebookPressable(
      key: const ValueKey('finance_date'),
      onTap: onPressed,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: strings.operationDate,
          suffixIcon: const Icon(Icons.event_rounded),
        ),
        child: Text(
          _label(context, strings),
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ),
    );
  }

  String _label(BuildContext context, AppStrings strings) {
    final locale = Localizations.localeOf(context).toString();
    final now = DateTime.now();
    final day = DateTime(date.year, date.month, date.day);
    final dayAndMonth = DateFormat.MMMMd(locale).format(day);
    if (day == DateTime(now.year, now.month, now.day)) {
      return '${strings.today}, $dayAndMonth';
    }
    if (day == DateTime(now.year, now.month, now.day - 1)) {
      return '${strings.yesterday}, $dayAndMonth';
    }
    return DateFormat.yMMMMd(locale).format(day);
  }
}
