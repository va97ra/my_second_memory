import 'package:flutter/material.dart';

/// Сколько записей дня в ячейку не поместилось.
class CalendarDayOverflow extends StatelessWidget {
  const CalendarDayOverflow({
    required this.count,
    required this.locale,
    required this.ink,
    super.key,
  });

  final int count;
  final String locale;
  final Color ink;

  static const _fontSize = 8.0;

  /// Высота строки при масштабе шрифта [textScale].
  static double extentFor(double textScale) => _fontSize * textScale;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Text(
          locale == 'ru' ? '+ ещё $count' : '+ $count more',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: ink.withValues(alpha: ink.a * 0.72),
                fontSize: _fontSize,
                fontWeight: FontWeight.w900,
                height: 1,
              ),
        ),
      );
}
