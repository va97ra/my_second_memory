import 'package:flutter/material.dart';

import 'finance_card_key.dart';

/// Остаток и клавиши справа от него. На узком экране и при крупном тексте
/// клавиши встают строкой ниже: ужимать число ради них незачем.
class FinanceBalanceRow extends StatelessWidget {
  const FinanceBalanceRow(
      {required this.balance, required this.keys, super.key});

  /// Столько остаётся числу, чтобы шестизначная сумма читалась с руки.
  static const _numberWidth = 140.0;

  final Widget balance;
  final List<Widget> keys;

  @override
  Widget build(BuildContext context) {
    final number = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: balance,
    );
    if (keys.isEmpty) return number;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final keyWidth = FinanceCardKey.width * scale;
    final keyHeight = FinanceCardKey.heightAt(scale);
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth <
            _numberWidth * scale + (keyWidth + 6) * keys.length) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              number,
              Row(
                spacing: 6,
                children: [
                  for (final key in keys)
                    Expanded(child: SizedBox(height: keyHeight, child: key)),
                ],
              ),
            ],
          );
        }
        return Row(
          spacing: 6,
          children: [
            Expanded(child: number),
            for (final key in keys)
              SizedBox(width: keyWidth, height: keyHeight, child: key),
          ],
        );
      },
    );
  }
}
