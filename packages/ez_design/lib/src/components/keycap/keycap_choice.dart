import 'package:flutter/material.dart';

import '../../themes/app_section.dart';
import 'keycap_button.dart';

/// Выбор одного из нескольких рядом клавиш: выбранная остаётся нажатой, как
/// кнопка диапазона на приёмнике.
class KeycapChoice<T> extends StatelessWidget {
  const KeycapChoice({
    required this.options,
    required this.selected,
    required this.onSelected,
    this.height = 44,
    super.key,
  });

  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: Row(
          spacing: 6,
          children: [
            for (final MapEntry(key: value, value: label) in options.entries)
              Expanded(child: _key(context, value, label)),
          ],
        ),
      );

  Widget _key(BuildContext context, T value, String label) {
    final held = value == selected;
    final (:face, :ink) =
        SectionScope.of(context).keyColors(context, lit: held);
    return Semantics(
      selected: held,
      child: KeycapButton(
        key: ValueKey(value),
        face: face,
        held: held,
        keyboard: true,
        onTap: () => onSelected(value),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: Theme.of(context)
                    .textTheme
                    .labelLarge
                    ?.copyWith(fontWeight: FontWeight.w700, color: ink),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
