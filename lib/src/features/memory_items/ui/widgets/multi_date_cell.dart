import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// День исходной записи виден, но выбрать его для копирования нельзя.
class MultiDateCell extends StatelessWidget {
  const MultiDateCell({
    super.key,
    required this.date,
    required this.selected,
    required this.onTap,
    required this.originalLabel,
  });

  final DateTime date;
  final bool selected;
  final VoidCallback? onTap;
  final String originalLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final label = MaterialLocalizations.of(context).formatFullDate(date);
    final original = onTap == null;
    final textColor = selected
        ? colors.onPrimary
        : original
            ? colors.onSurfaceVariant
            : colors.onSurface;
    final cell = NotebookPressable(
      keyboard: true,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: selected
                ? colors.primary
                : original
                    ? colors.surface
                    : colors.surfaceContainer,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? colors.primary : colors.outlineVariant,
            ),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${date.day}',
                semanticsLabel: original ? '$label, $originalLabel' : label,
                style: TextStyle(
                  color: textColor,
                  decoration: original ? TextDecoration.lineThrough : null,
                  decorationColor: textColor,
                  fontWeight: original ? FontWeight.w500 : FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return Semantics(
      selected: selected,
      child: original
          ? Tooltip(
              message: originalLabel, excludeFromSemantics: true, child: cell)
          : cell,
    );
  }
}
