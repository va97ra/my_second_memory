import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

import 'settings_toggle.dart';

/// Строка настроек: широкая клавиша со значком, названием и справа — что
/// выбрано сейчас. Строка, которую не жмут, лежит табличкой.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    this.value,
    this.note,
    this.trailing,
    this.onTap,
    this.lit = true,
    this.toggled,
    this.enabled = true,
  });

  final IconData icon;
  final Color color;
  final String title;

  /// Выбранное значение.
  final String? value;

  /// Пояснение второй строкой: только там, где без него непонятно.
  final Widget? note;

  /// Правый край. Без него у переключателя стоит рычажок, а у строки,
  /// которая что-то открывает, — стрелка.
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Горит ли значок. Выключенное стоит серым.
  final bool lit;

  /// Включена ли настройка, если это переключатель.
  final bool? toggled;

  /// Недоступная строка видна, но не нажимается: так остаётся видно, что
  /// настройка есть и от чего она зависит.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final content = Opacity(
      opacity: enabled ? 1 : 0.45,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 50),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 12, 8),
          child: Row(
            children: [
              Icon(
                icon,
                size: 21,
                color: lit
                    ? legibleOn(color, colors.surface)
                    : colors.onSurfaceVariant,
              ),
              const SizedBox(width: 13),
              Expanded(child: _words(theme)),
              if (_edge(colors) case final edge?) ...[
                const SizedBox(width: 10),
                edge,
              ],
            ],
          ),
        ),
      ),
    );
    if (onTap == null) return NotebookCardSurface(child: content);
    return Semantics(
      toggled: toggled,
      child: KeycapButton(
        face: colors.surface,
        keyboard: true,
        onTap: enabled ? onTap : null,
        feel: switch (toggled) {
          null => PressFeel.key,
          true => PressFeel.switchOff,
          false => PressFeel.switchOn,
        },
        child: Padding(
          padding: const EdgeInsets.only(bottom: Keycap.depth),
          child: content,
        ),
      ),
    );
  }

  Widget _words(ThemeData theme) {
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      height: 1.25,
    );
    // Не поместились рядом — значение уходит под название целиком.
    final line = Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 10,
      children: [
        Text(
          title,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurface,
            fontSize: 15,
            fontWeight: FontWeight.w600,
            height: 1.25,
          ),
        ),
        if (value case final value?) Text(value, style: muted),
      ],
    );
    final note = this.note;
    if (note == null) return line;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        line,
        DefaultTextStyle.merge(
          style: muted?.copyWith(fontSize: 12.5),
          child: note,
        ),
      ],
    );
  }

  Widget? _edge(ColorScheme colors) {
    if (trailing case final trailing?) return trailing;
    if (toggled case final toggled?) return SettingsToggle(value: toggled);
    if (onTap == null) return null;
    return Icon(AppIcons.chevron, size: 18, color: colors.onSurfaceVariant);
  }
}
