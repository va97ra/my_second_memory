import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'ledger_rules.dart';

/// Число крупно, под ним месяц. Год пишется, только если он не текущий.
class LedgerDate extends StatelessWidget {
  const LedgerDate(this.date, {super.key});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final text = Theme.of(context).textTheme;
    final small = text.labelSmall?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w700,
      height: 1.1,
    );
    final thisYear = date.year == DateTime.now().year;
    return Semantics(
      label: DateFormat.yMMMMd(locale).format(date),
      excludeSemantics: true,
      child: SizedBox(
        width: ledgerDateWidth,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 9, 7, 9),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              children: [
                Text(
                  '${date.day}',
                  style: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
                Text(
                  DateFormat.MMM(locale).format(date).replaceAll('.', ''),
                  style: small,
                ),
                if (!thisYear) Text('${date.year}', style: small),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
