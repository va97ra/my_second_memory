import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/memory_card/memory_item_presentation.dart';
import '../../../../shared/ui/memory_card/memory_seal.dart';
import '../../../../shared/ui/memory_card/sticker_paper.dart';
import 'memory_sticker_content.dart';
import 'memory_sticker_done_box.dart';
import 'memory_sticker_strip.dart';

/// Сама карточка: бумага, полоса вида и даты, текст и квадратик выполнения.
class MemoryStickerFace extends StatelessWidget {
  const MemoryStickerFace({
    super.key,
    required this.item,
    required this.stamp,
    this.lifted = false,
    this.onOpen,
    this.onAction,
    this.sealed = true,
    this.sealMark,
  });

  final MemoryItem item;
  final StickerStamp stamp;
  final bool lifted;
  final VoidCallback? onOpen;
  final VoidCallback? onAction;

  /// Лежит ли на сделанном деле оттиск: его ещё нет, пока печать летит.
  final bool sealed;

  /// Помечает место оттиска для летящей печати.
  final GlobalKey? sealMark;

  @override
  Widget build(BuildContext context) {
    final content = MemoryStickerContent(item: item);
    return PressPulse(
      child: StickerPaper(
        id: ('memory', item.id),
        accent: memoryAccentColor(AppThemeColors.of(context), item),
        lifted: lifted,
        festive: item.type == MemoryType.birthday,
        done: item.isDone,
        strip: MemoryStickerStrip(
          key: ValueKey('memory_sticker_strip_${item.id}'),
          item: item,
          stamp: stamp,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (item.isDone)
              MemorySeal(
                item: item,
                // Левее квадратика с галочкой и ниже названия.
                alignment: const Alignment(-0.45, 0.95),
                inked: sealed,
                mark: sealMark,
              ),
            if (onOpen == null)
              content
            else
              NotebookPressable(
                onTap: onOpen,
                keyboard: true,
                borderRadius: BorderRadius.zero,
                pulse: false,
                feel: PressFeel.card,
                child: content,
              ),
            Positioned(
              right: 0,
              bottom: 0,
              child: item.isArchived
                  ? IconButton(
                      key: ValueKey('memory_sticker_restore_${item.id}'),
                      tooltip: AppStrings.of(context).restoreRecord,
                      constraints:
                          const BoxConstraints.tightFor(width: 44, height: 44),
                      icon: const Icon(Icons.unarchive_rounded, size: 21),
                      onPressed: onAction,
                    )
                  : MemoryStickerDoneBox(
                      key: ValueKey('memory_sticker_done_${item.id}'),
                      isDone: item.isDone,
                      onToggle: onAction,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
