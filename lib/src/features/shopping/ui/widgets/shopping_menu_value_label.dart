import 'package:flutter/material.dart';

/// Строка меню закупки «название — значение»: «Дата  Завтра», «Чек  1234 ₽».
class ShoppingMenuValueLabel extends StatelessWidget {
  const ShoppingMenuValueLabel({
    super.key,
    required this.label,
    required this.value,
    required this.width,
  });

  final String label;
  final String value;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Row(
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ),
        ],
      ),
    );
  }
}
