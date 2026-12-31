import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/finance_controller.dart';
import '../../state/finance_preferences.dart';
import '../../state/finance_receipt_capture.dart';
import 'finance_card_key.dart';

/// Трата по QR-коду кассового чека.
class FinanceReceiptButton extends ConsumerStatefulWidget {
  const FinanceReceiptButton({super.key});

  @override
  ConsumerState<FinanceReceiptButton> createState() =>
      _FinanceReceiptButtonState();
}

class _FinanceReceiptButtonState extends ConsumerState<FinanceReceiptButton> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    return FinanceCardKey(
      key: const ValueKey('finance_scan_receipt'),
      onTap: _busy ? null : _scan,
      icon: _busy
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(AppIcons.scan),
      label: AppStrings.of(context).financeReceiptButton,
    );
  }

  Future<void> _scan() async {
    if (_busy) return;
    setState(() => _busy = true);
    final strings = AppStrings.of(context);
    final repository = ref.read(financeRepositoryProvider);
    try {
      final FinanceReceipt? receipt;
      try {
        receipt = await ref.read(financeReceiptCaptureProvider)();
      } on FormatException {
        if (mounted) _message(strings.financeReceiptUnreadable);
        return;
      } catch (_) {
        if (mounted) _message(strings.financeReceiptPhotoFailed);
        return;
      }
      if (receipt == null || !mounted) return;
      if (!identical(repository, ref.read(financeRepositoryProvider))) {
        _message(strings.financeReceiptSaveFailed);
        return;
      }

      final ({FinanceEntry? entry, bool added}) result;
      try {
        result =
            await ref.read(financeControllerProvider.notifier).importReceipt(
                  receipt,
                  category: strings.financeReceiptCategory,
                );
      } catch (_) {
        if (mounted) _message(strings.financeReceiptSaveFailed);
        return;
      }
      if (!mounted ||
          !identical(repository, ref.read(financeRepositoryProvider))) {
        return;
      }

      final entry = result.entry;
      if (entry == null) {
        _message(strings.financeReceiptInShopping);
        return;
      }
      ref.read(financeMonthProvider.notifier).show(entry.occurredOn);
      final amount = strings.money(entry.amount, entry.currencyCode);
      try {
        await ref
            .read(financeCurrencyProvider.notifier)
            .select(entry.currencyCode);
      } catch (_) {
        if (mounted) _message(strings.financeReceiptCurrencyFailed);
        return;
      }
      if (!mounted) return;
      _message(result.added
          ? strings.financeReceiptSaved(amount)
          : strings.financeReceiptDuplicate(amount));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String text) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(text)));
  }
}
