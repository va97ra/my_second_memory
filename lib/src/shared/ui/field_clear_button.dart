import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// Стирает набранное в строке. Это часть строки, а не клавиша: рядом бывает
/// клавиша, закрывающая поиск, и два одинаковых крестика путали бы.
class FieldClearButton extends StatelessWidget {
  const FieldClearButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
  });

  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: NotebookPressable(
          onTap: onPressed,
          keyboard: true,
          child: SizedBox.square(
            dimension: 44,
            child: Icon(
              Icons.cancel_rounded,
              size: 20,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
}
