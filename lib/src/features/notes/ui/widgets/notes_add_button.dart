import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// Круглая клавиша с плюсом: новая записка.
class NotesAddButton extends StatelessWidget {
  const NotesAddButton({super.key, required this.onPressed});

  static const size = 56.0;

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final color = SectionScope.of(context).color(context);
    final label = AppStrings.of(context).newNote;

    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        child: SizedBox(
          width: size,
          height: size,
          child: KeycapButton(
            key: const ValueKey('notes_add'),
            face: color,
            radius: size / 2,
            keyboard: true,
            onTap: onPressed,
            child: Icon(AppIcons.add, size: 28, color: readableInkOn(color)),
          ),
        ),
      ),
    );
  }
}
