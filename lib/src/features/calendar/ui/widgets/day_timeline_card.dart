import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/memory_card/memory_card_paper.dart';

/// Бумага таблички на шкале; что на ней написано, решает [child].
class DayTimelineCard extends StatelessWidget {
  const DayTimelineCard({
    super.key,
    required this.selected,
    required this.child,
  });

  static final _radius = BorderRadius.circular(8);

  final bool selected;
  final Widget child;

  @override
  Widget build(BuildContext context) => PaperSheet(
        child: Builder(
          builder: (context) {
            final colors = Theme.of(context).colorScheme;
            return DecoratedBox(
              decoration: MemoryCardPaper.surface(context, _radius).copyWith(
                border: Border.all(
                  color: selected ? colors.primary : colors.outlineVariant,
                  width: selected ? 2 : 1,
                ),
                boxShadow: notebookSurfaceShadow(
                  context,
                  NotebookSurfaceDepth.card,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(7),
                child: child,
              ),
            );
          },
        ),
      );
}
