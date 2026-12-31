import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/ui/keycap_picker_sheet.dart';
import '../../state/finance_currencies.dart';
import '../../state/finance_preferences.dart';
import 'currency_converter_sheet.dart';

/// Валюта журнала и конвертер рядом с ней. Свёрнутой валюта — три буквы, в
/// списке — с названием: код узнают не все.
class FinanceLedgerCurrency extends ConsumerWidget {
  const FinanceLedgerCurrency({required this.currency, super.key});

  final String currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        NotebookPressable(
          key: const ValueKey('finance_currency'),
          keyboard: true,
          onTap: () => _pick(context, ref, strings),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  currency,
                  style: theme.textTheme.labelLarge
                      ?.copyWith(color: muted, fontWeight: FontWeight.w700),
                ),
                Icon(Icons.unfold_more_rounded, size: 18, color: muted),
              ],
            ),
          ),
        ),
        Tooltip(
          message: strings.currencyConverter,
          child: NotebookPressable(
            key: const ValueKey('finance_converter'),
            keyboard: true,
            onTap: () => showCurrencyConverterSheet(
              context,
              ledgerCurrency: currency,
            ),
            child: SizedBox.square(
              dimension: 44,
              child: Icon(AppIcons.converter, size: 20, color: muted),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _pick(
    BuildContext context,
    WidgetRef ref,
    AppStrings strings,
  ) async {
    final picked = await showKeycapMenu(
      context,
      options: [
        for (final code in financeCurrencyCodes)
          KeycapOption(
            code,
            strings.currencyLabel(code),
            lit: code == currency,
          ),
      ],
    );
    if (picked == null) return;
    await ref.read(financeCurrencyProvider.notifier).select(picked);
  }
}
