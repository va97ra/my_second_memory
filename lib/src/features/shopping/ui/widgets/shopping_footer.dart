import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import 'shopping_footer_summary.dart';

/// Закреплённый итог закупки. Когда доступно действие, вся плашка — кнопка.
class ShoppingFooter extends StatefulWidget {
  const ShoppingFooter({
    super.key,
    required this.list,
    required this.currencyCode,
    required this.onConfirm,
    required this.onReopen,
  });

  final ShoppingList list;
  final String currencyCode;
  final Future<void> Function() onConfirm;
  final Future<void> Function() onReopen;

  @override
  State<ShoppingFooter> createState() => _ShoppingFooterState();
}

class _ShoppingFooterState extends State<ShoppingFooter> {
  bool _busy = false;

  Future<void> _submit(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = widget.list;
    final hasAction = list.isConfirmed || canConfirmShopping(list);
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: Alignment.bottomCenter,
      child: list.items.isEmpty && !hasAction
          ? const SizedBox(width: double.infinity)
          : SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: SizedBox(
                width: double.infinity,
                child: _panel(context, hasAction: hasAction),
              ),
            ),
    );
  }

  Widget _panel(BuildContext context, {required bool hasAction}) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final confirmed = widget.list.isConfirmed;
    final amount = formatMoneyWithMark(
      widget.list.spent.toString(),
      widget.list.spentCurrencyCode ?? widget.currencyCode,
    );
    final content = ShoppingFooterSummary(
      title: widget.list.receipt == null
          ? strings.shoppingTotal
          : strings.shoppingTotalByReceipt,
      amount: amount,
      action: hasAction
          ? (confirmed ? strings.shoppingReopen : strings.shoppingConfirm)
          : null,
      icon: confirmed ? Icons.undo_rounded : Icons.check_rounded,
      busy: _busy,
    );
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
    );
    const insets = EdgeInsets.symmetric(horizontal: 12, vertical: 8);
    const minimumSize = Size(0, 68);
    if (!hasAction) {
      return Card(
        margin: EdgeInsets.zero,
        shape: shape,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 68),
          child: Padding(padding: insets, child: content),
        ),
      );
    }
    if (confirmed) {
      return OutlinedButton(
        key: const ValueKey('shopping_reopen'),
        onPressed: _busy ? null : () => _submit(widget.onReopen),
        style: OutlinedButton.styleFrom(
          minimumSize: minimumSize,
          padding: insets,
          shape: shape,
        ),
        child: content,
      );
    }
    final shades = AccentShades.of(theme.colorScheme.primary);
    return FilledButton(
      key: const ValueKey('shopping_confirm'),
      onPressed: _busy ? null : () => _submit(widget.onConfirm),
      style: FilledButton.styleFrom(
        backgroundColor: shades.deep,
        foregroundColor: readableInkOn(shades.deep),
        elevation: 0,
        side: BorderSide.none,
        minimumSize: minimumSize,
        padding: insets,
        shape: shape,
      ),
      child: content,
    );
  }
}
