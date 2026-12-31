import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// Вариант на выбор в листе: широкая клавиша, выбранная остаётся нажатой и
/// горит.
class ChoiceRow extends StatelessWidget {
  const ChoiceRow({
    super.key,
    required this.selected,
    required this.onTap,
    required this.child,
    this.height = 52,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  final double height;

  @override
  Widget build(BuildContext context) {
    final (:face, :ink) =
        SectionScope.of(context).keyColors(context, lit: selected);
    return Semantics(
      selected: selected,
      child: KeycapButton(
        face: face,
        held: selected,
        keyboard: true,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: height),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 12, 6 + Keycap.depth),
            child: Row(
              children: [
                Expanded(
                  child: DefaultTextStyle.merge(
                    style: TextStyle(color: ink),
                    child: child,
                  ),
                ),
                if (selected) Icon(AppIcons.check, color: ink),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
