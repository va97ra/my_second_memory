import 'dart:math' as math;

import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// Просвет между клавишами прибора: по вертикали, по горизонтали и до края.
const double deviceKeyGap = 8;

/// Чем клавиша занята: от этого её цвет.
///
/// Цифры светлее служебных, столбец действий подкрашен, «равно» закрашено
/// целиком, а сброс красный — как на настольных калькуляторах семидесятых.
enum DeviceKeyRole { digit, service, memory, clear, operation, result }

/// Клавиша прибора: калькулятора и конвертера.
class DeviceKey extends StatelessWidget {
  const DeviceKey({
    required this.label,
    required this.onPressed,
    this.icon,
    this.selected = false,
    this.role = DeviceKeyRole.digit,
    super.key,
  });

  final String label;

  /// Значок вместо подписи. Нужен там, где знака нет в шрифте: `⌫` приезжал
  /// из системного набора символов и выделялся чужим рисунком среди остальных
  /// клавиш.
  final IconData? icon;

  /// `null` — нажимать сейчас незачем: клавиша стоит на месте, но погашена.
  final VoidCallback? onPressed;
  final bool selected;
  final DeviceKeyRole role;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final baseColor = _face(context);
    final enabledInk = readableInkOn(baseColor);
    final inkColor = enabled ? enabledInk : enabledInk.withValues(alpha: 0.38);
    final key = Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      label: label,
      child: KeycapButton(
        face: baseColor,
        held: selected,
        feel: PressFeel.typing,
        onTap: onPressed,
        child: LayoutBuilder(
          builder: (context, constraints) => Center(
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                // Подпись лежит под линзой экранной клавиши. Системный шрифт
                // сохраняет разборчивыми `÷` и надстрочные `ˣ ʸ ⁻`.
                child: icon == null
                    ? DefaultTextStyle(
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: _labelSize(constraints),
                          color: inkColor,
                        ),
                        child: Text(label, maxLines: 1),
                      )
                    : Icon(
                        icon,
                        size: _labelSize(constraints),
                        color: inkColor,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
    // Значок без слов: что он делает, видно по долгому нажатию.
    return icon == null
        ? key
        : Tooltip(message: label, excludeFromSemantics: true, child: key);
  }

  Color _face(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final section = SectionScope.of(context).color(context);
    Color tinted(double share) => Color.lerp(colors.surface, section, share)!;
    if (selected) return tinted(0.4);
    return switch (role) {
      DeviceKeyRole.digit => colors.surface,
      DeviceKeyRole.service ||
      DeviceKeyRole.memory =>
        Color.lerp(colors.surface, colors.onSurface, 0.2)!,
      DeviceKeyRole.clear => AppPalette.danger,
      DeviceKeyRole.operation => tinted(0.26),
      DeviceKeyRole.result => section,
    };
  }

  /// Знак живёт по размеру клавиши, а не по общему размеру текста: на
  /// клавиатуре во весь экран цифра шрифта абзаца выглядит потерянной. Длинным
  /// подписям вроде «sin» этого размера не хватит, и [FittedBox] ужмёт их
  /// обратно по ширине.
  double _labelSize(BoxConstraints constraints) {
    final side = math.min(constraints.maxWidth, constraints.maxHeight);
    if (!side.isFinite) return 16;
    return (side * 0.42).clamp(16.0, 32.0);
  }
}
