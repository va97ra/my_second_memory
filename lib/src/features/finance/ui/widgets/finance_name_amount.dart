import 'package:flutter/material.dart';

/// Название слева и сумма у правого края. Не поместились рядом — сумма
/// уходит на свою строку, а не ужимает название.
class FinanceNameAmount extends StatelessWidget {
  const FinanceNameAmount({
    required this.name,
    required this.amount,
    this.mark,
    this.nameStyle,
    this.amountStyle,
    super.key,
  });

  final String name;
  final String amount;

  /// Цветная точка перед названием — та же, что на полосе категорий.
  final Color? mark;
  final TextStyle? nameStyle;
  final TextStyle? amountStyle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final strong = text.bodyMedium?.copyWith(fontWeight: FontWeight.w700);
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      children: [
        Text.rich(
          TextSpan(
            children: [
              if (mark case final mark?)
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 9),
                    child: DecoratedBox(
                      decoration:
                          BoxDecoration(color: mark, shape: BoxShape.circle),
                      child: const SizedBox.square(dimension: 9),
                    ),
                  ),
                ),
              TextSpan(text: name),
            ],
          ),
          style: nameStyle ?? strong,
        ),
        Text(amount, style: amountStyle ?? strong),
      ],
    );
  }
}
