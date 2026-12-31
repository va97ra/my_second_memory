import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

import 'keycap_picker_sheet.dart';

/// Поле с выбором: на клавише стоит то, что выбрано сейчас, а нажатие
/// открывает лист с остальными вариантами.
class KeycapSelect<T> extends StatelessWidget {
  const KeycapSelect({
    required this.selected,
    required this.options,
    required this.onSelected,
    this.label,
    this.short = false,
    super.key,
  });

  final T selected;
  final List<KeycapOption<T>> options;
  final ValueChanged<T> onSelected;

  /// Что выбирают: мелко над выбранным и заголовком листа.
  final String? label;

  /// Варианты — числа: в листе они стоят сеткой, а не столбиком.
  final bool short;

  /// Вариант завёрнут в запись: `null` — тоже выбор, и от закрытого листа его
  /// надо отличать.
  Future<void> _pick(BuildContext context) async {
    final wrapped = [
      for (final option in options)
        KeycapOption(
          (value: option.value),
          option.label,
          icon: option.icon,
          detail: option.detail,
          lit: option.value == selected,
          key: option.key,
        ),
    ];
    final picked = short
        ? await showKeycapPicker(
            context,
            title: label ?? '',
            selected: (value: selected),
            minWidth: 52,
            options: wrapped,
          )
        : await showKeycapMenu(context, title: label, options: wrapped);
    if (picked != null) onSelected(picked.value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (:face, :ink) = SectionScope.of(context).keyColors(context, lit: false);
    final current = options.where((option) => option.value == selected);
    final quiet = theme.textTheme.labelSmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);

    Widget line(String text, TextStyle? style) => Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style,
        );

    return KeycapButton(
      face: face,
      keyboard: true,
      onTap: () => _pick(context),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 8, 6 + Keycap.depth),
          child: Row(
            spacing: 4,
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (label case final label?) line(label, quiet),
                    for (final option in current.take(1)) ...[
                      line(
                        option.label,
                        theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700, color: ink),
                      ),
                      if (option.detail case final detail?) line(detail, quiet),
                    ],
                  ],
                ),
              ),
              Icon(Icons.unfold_more_rounded, size: 20, color: ink),
            ],
          ),
        ),
      ),
    );
  }
}
