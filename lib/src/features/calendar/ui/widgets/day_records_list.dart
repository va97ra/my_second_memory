import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../shared/ui/memory_card/sticker_paper.dart';
import '../../../memory_items/memory_items.dart';

/// Один ряд над шкалой. Следующие записи листаются вбок, часы — по вертикали.
class DayRecordsList extends StatelessWidget {
  const DayRecordsList({super.key, required this.itemIds});

  final List<String> itemIds;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      const edge = StickerPaper.gridEdge;
      const gap = StickerPaper.gridGap;
      const padding = EdgeInsets.fromLTRB(
        edge,
        StickerPaper.headroom,
        edge,
        6,
      );
      final width = constraints.maxWidth;
      final columns = memoryStickerColumns(width);
      final side = math.min(
        (width - padding.horizontal - gap * (columns - 1)) / columns,
        constraints.maxHeight - padding.vertical,
      );
      return SizedBox(
        height: side + padding.vertical,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: padding,
          itemCount: itemIds.length,
          separatorBuilder: (_, __) => const SizedBox(width: gap),
          itemBuilder: (context, index) => SizedBox.square(
            dimension: side,
            child: MemorySticker(
              key: ValueKey(itemIds[index]),
              itemId: itemIds[index],
              stamp: StickerStamp.time,
            ),
          ),
        ),
      );
    });
  }
}
