import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// Доход с плюсом зелёным, расход с минусом красным, оба читаются на [ground].
/// У нуля знака нет.
class SignedMoney extends StatelessWidget {
  const SignedMoney({
    required this.amount,
    required this.currencyCode,
    required this.income,
    this.style,
    this.ground,
    super.key,
  });

  final String amount;
  final String currencyCode;
  final bool income;
  final TextStyle? style;

  /// На чём написано. По умолчанию — бумага страницы.
  final Color? ground;

  String get _sign => num.tryParse(amount) == 0
      ? ''
      : income
          ? '+'
          : '−';

  @override
  Widget build(BuildContext context) => Text(
        '$_sign'
        '${AppStrings.of(context).money(amount, currencyCode)}',
        style: style?.copyWith(
          color: legibleOn(
            income ? AppPalette.income : AppPalette.expense,
            ground ?? paperColorOf(context),
          ),
          fontWeight: FontWeight.w800,
        ),
      );
}
