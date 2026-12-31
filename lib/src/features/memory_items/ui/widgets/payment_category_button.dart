import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/keycap_picker_sheet.dart';

/// Категория платежа: в строке стоит нынешняя, остальные — в листе.
class PaymentCategoryButton extends StatelessWidget {
  const PaymentCategoryButton({
    required this.category,
    required this.locale,
    required this.onChanged,
    super.key,
  });

  final PaymentCategory category;
  final String locale;
  final ValueChanged<PaymentCategory> onChanged;

  @override
  Widget build(BuildContext context) => NotebookPressable(
        key: const ValueKey('payment_category'),
        keyboard: true,
        onTap: () => _pick(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    category.label(locale),
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const Icon(Icons.unfold_more_rounded, size: 20),
              ],
            ),
          ),
        ),
      );

  Future<void> _pick(BuildContext context) async {
    final picked = await showKeycapMenu(
      context,
      options: [
        for (final value in PaymentCategory.values)
          KeycapOption(value, value.label(locale), lit: value == category),
      ],
    );
    if (picked != null) onChanged(picked);
  }
}
