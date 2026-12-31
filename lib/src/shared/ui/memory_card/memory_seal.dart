import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import 'done_paper.dart';
import 'memory_card_labels.dart';

/// Красный оттиск «Выполнено» на бумаге сделанного дела. Лежит под текстом:
/// чернила прозрачные, и слова сквозь них читаются.
class MemorySeal extends StatelessWidget {
  const MemorySeal({
    super.key,
    required this.item,
    required this.alignment,
    this.inked = true,
    this.mark,
  });

  final MemoryItem item;

  /// В каком углу листка стоит печать.
  final Alignment alignment;

  /// Печать уже ударила. Пока нет — место под оттиск есть, а чернил нет.
  final bool inked;

  /// Помечает место оттиска для летящей печати.
  final GlobalKey? mark;

  /// Больше этого печать не растёт и на широком экране.
  static const _most = 112.0;

  @override
  Widget build(BuildContext context) {
    final turn = item.id.codeUnits.fold(0, (sum, unit) => sum + unit) % 5;
    return LayoutBuilder(
      builder: (context, box) {
        final diameter = (box.biggest.shortestSide * 0.74).clamp(0.0, _most);
        return Align(
          alignment: alignment,
          child: SizedBox.square(
            key: mark,
            dimension: diameter,
            child: inked
                ? SealPrint(
                    word: memoryDoneLabel(context, item) ?? '',
                    ink: legibleOn(
                      AppPalette.sealInk,
                      donePaperOf(context),
                      ratio: 2.6,
                    ),
                    diameter: diameter,
                    lean: -0.30 + turn * 0.05,
                  )
                : null,
          ),
        );
      },
    );
  }
}
