import 'package:flutter/material.dart';

import 'keycap_grid.dart';
import 'keycap_tile.dart';
import 'rows/choice_row.dart';

/// Одна клавиша листа: что на ней написано и что вернуть, когда её нажали.
class KeycapOption<T> {
  const KeycapOption(
    this.value,
    this.label, {
    this.icon,
    this.detail,
    this.style,
    this.lit = false,
    this.danger = false,
    this.key,
  });

  final T value;
  final String label;
  final IconData? icon;

  /// Что сейчас стоит или чем вариант отличается.
  final String? detail;

  /// Свой шрифт надписи: у выбора шрифта и размера она сама себе образец.
  final TextStyle? style;

  /// Клавиша нажата и горит: это выбрано или включено.
  final bool lit;

  /// Действие, которое убирает запись.
  final bool danger;
  final Key? key;
}

/// Лист с короткими вариантами: все сразу перед глазами, выбранный нажат.
Future<T?> showKeycapPicker<T>(
  BuildContext context, {
  required String title,
  required List<KeycapOption<T>> options,
  required T selected,
  double minWidth = 100,
}) =>
    _show(
      context,
      title: title,
      keys: (pick) => KeycapGrid(
        even: true,
        minWidth: minWidth,
        children: [
          for (final option in options)
            KeycapTile(
              key: option.key ?? ValueKey('option_${option.value}'),
              label: option.label,
              icon: option.icon,
              held: option.value == selected,
              onTap: () => pick(option.value),
            ),
        ],
      ),
    );

/// Лист с действиями и длинными вариантами: по широкой клавише на каждый.
Future<T?> showKeycapMenu<T>(
  BuildContext context, {
  required List<KeycapOption<T>> options,
  String? title,
}) =>
    _show(
      context,
      title: title,
      keys: (pick) => Column(
        spacing: 4,
        children: [
          for (final option in options)
            ChoiceRow(
              key: option.key,
              selected: option.lit,
              onTap: () => pick(option.value),
              child: _MenuLabel(option),
            ),
        ],
      ),
    );

Future<T?> _show<T>(
  BuildContext context, {
  required String? title,
  required Widget Function(ValueChanged<T> pick) keys,
}) =>
    showModalBottomSheet<T>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              if (title != null)
                Text(title, style: Theme.of(sheet).textTheme.titleLarge),
              keys(Navigator.of(sheet).pop),
            ],
          ),
        ),
      ),
    );

class _MenuLabel extends StatelessWidget {
  const _MenuLabel(this.option);

  final KeycapOption<Object?> option;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = option.danger ? theme.colorScheme.error : null;
    final quiet = option.lit ? null : theme.colorScheme.onSurfaceVariant;
    return Row(
      spacing: 14,
      children: [
        if (option.icon case final icon?)
          Icon(icon,
              size: 22, color: ink ?? DefaultTextStyle.of(context).style.color),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                option.label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: ink,
                ).merge(option.style),
              ),
              if (option.detail case final detail?)
                Text(
                  detail,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontFamily: option.style?.fontFamily,
                    color: quiet ?? DefaultTextStyle.of(context).style.color,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
