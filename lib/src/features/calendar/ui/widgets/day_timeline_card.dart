import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/memory_card/done_paper.dart';

/// Лист на шкале дня: и новый, который растягивают, и готовая запись. Сбоку
/// полоса её цвета, остальное решает [child].
class DayTimelineCard extends StatelessWidget {
  const DayTimelineCard({
    super.key,
    required this.accent,
    required this.selected,
    required this.child,
    this.done = false,
  });

  static const _stripWidth = 6.0;
  static final _radius = BorderRadius.circular(8);

  final Color accent;

  /// Лист в руках: его край обведён, за него тянут.
  final bool selected;

  /// Дело сделано: бумага серая, как у всех выполненных.
  final bool done;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: paperDecoration(
        context,
        color: done ? donePaperOf(context) : null,
        radius: _radius,
        boxShadow: notebookSurfaceShadow(context, NotebookSurfaceDepth.card),
      ),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: _radius,
          border: Border.all(
            color: selected ? colors.primary : colors.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: _radius,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ColoredBox(
                color: accent,
                child: const SizedBox(width: _stripWidth),
              ),
              Expanded(child: done ? DoneInk(child: child) : child),
            ],
          ),
        ),
      ),
    );
  }
}
