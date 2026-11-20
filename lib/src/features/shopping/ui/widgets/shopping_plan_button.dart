import 'package:flutter/material.dart';

/// Кнопка с выпадающим списком: значок, что выбрано сейчас, и галочка вниз.
class ShoppingPlanButton<T> extends StatelessWidget {
  const ShoppingPlanButton({
    super.key,
    required this.icon,
    required this.label,
    required this.options,
    required this.onSelected,
  });

  final IconData icon;
  final String label;
  final List<(T, String)> options;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    // Без волны Material: она рисуется на общем слое и гасит задник
    // страницы. Нажатие в приложении — притенение, а не вспышка.
    return Theme(
      data: theme.copyWith(
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
      ),
      child: PopupMenuButton<T>(
        tooltip: label,
        onSelected: onSelected,
        itemBuilder: (context) => [
          for (final (value, text) in options)
            PopupMenuItem(value: value, child: Text(text)),
        ],
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            // Подложка та же, что у карточек темы: на коже без неё рамка
            // читалась дырой в странице.
            color: Theme.of(context).cardTheme.color ??
                Theme.of(context).cardColor,
            border: Border.all(color: colors.primary.withValues(alpha: 0.6)),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: colors.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              Icon(Icons.expand_more_rounded, size: 18, color: colors.primary),
            ],
          ),
        ),
      ),
    );
  }
}
