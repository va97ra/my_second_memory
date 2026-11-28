import 'package:ez_core/ez_core.dart';
import 'package:flutter/material.dart';

class ShoppingFooterSummary extends StatelessWidget {
  const ShoppingFooterSummary({
    super.key,
    required this.amount,
    required this.action,
    required this.icon,
    required this.busy,
  });

  final String amount;
  final String? action;
  final IconData icon;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = DefaultTextStyle.of(context).style.color;
    return Row(
      children: [
        Expanded(
          flex: 7,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.of(context).shoppingTotal,
                style: theme.textTheme.labelLarge?.copyWith(color: ink),
              ),
              if (action case final label?) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (busy)
                      SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: ink),
                      )
                    else
                      Icon(icon, size: 16, color: ink),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        label,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          flex: 3,
          fit: FlexFit.tight,
          child: Text(
            amount,
            key: const ValueKey('shopping_total'),
            textAlign: TextAlign.end,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: ink,
            ),
          ),
        ),
      ],
    );
  }
}
