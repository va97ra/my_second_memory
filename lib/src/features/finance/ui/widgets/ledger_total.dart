import 'package:ez_core/ez_core.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/signed_money.dart';

/// Итог графы: подпись и сумма под ней.
class LedgerTotal extends StatelessWidget {
  const LedgerTotal({
    required this.income,
    required this.amount,
    required this.currencyCode,
    super.key,
  });

  final bool income;
  final String amount;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 12, 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            income ? strings.income : strings.expense,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: SignedMoney(
              amount: amount,
              currencyCode: currencyCode,
              income: income,
              style: theme.textTheme.titleMedium,
            ),
          ),
        ],
      ),
    );
  }
}
