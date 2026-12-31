import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// Бумага сделанного дела: одна и та же у всех, какого бы цвета дело ни было.
Color donePaperOf(BuildContext context) => Color.alphaBlend(
      AppPalette.done.withValues(alpha: 0.46),
      paperColorOf(context),
    );

/// Приглушённые чернила на серой бумаге. Обычный их цвет подобран к белому и
/// чёрному листу, а на сером слова пришлось бы разбирать.
class DoneInk extends StatelessWidget {
  const DoneInk({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final ink = legibleOn(
      colors.onSurfaceVariant,
      donePaperOf(context),
      ratio: 5.4,
    );
    return Theme(
      data: theme.copyWith(
        colorScheme: colors.copyWith(onSurfaceVariant: ink),
      ),
      child: child,
    );
  }
}
