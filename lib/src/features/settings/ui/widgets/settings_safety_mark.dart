import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// Клавиша со значком в кружке, подписью и состоянием. Состояние сказано
/// словами, цвет его только повторяет.
class SettingsSafetyMark extends StatelessWidget {
  const SettingsSafetyMark({
    required this.icon,
    required this.title,
    required this.state,
    required this.color,
    required this.onTap,
    super.key,
  });

  static const _size = 40.0;

  final IconData icon;
  final String title;
  final String state;

  /// `null` — выключено.
  final Color? color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final ink = color == null
        ? colors.onSurfaceVariant
        : legibleOn(color!, colors.surface);
    return Expanded(
      child: KeycapButton(
        face: colors.surface,
        onTap: onTap,
        keyboard: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 12 + Keycap.depth),
          child: Column(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ink.withValues(alpha: 0.18),
                  border: Border.all(color: ink, width: 2),
                ),
                child: SizedBox.square(
                  dimension: _size,
                  child: Icon(icon, size: 20, color: ink),
                ),
              ),
              const SizedBox(height: 7),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
              Text(
                state,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
