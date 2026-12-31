import 'dart:math' as math;

import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

import 'sticker_strip_label.dart';

/// Подписи на цветной полосе листка: слева и, если есть, справа.
class StickerStrip extends StatelessWidget {
  const StickerStrip({
    super.key,
    required this.accent,
    required this.label,
    this.trailingLabel,
  });

  final Color accent;
  final String label;
  final String? trailingLabel;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      color: readableInkOn(accent),
      fontSize: 8.5,
      fontWeight: FontWeight.w800,
      height: 1,
    );

    return Padding(
      // Булавка воткнута в верх полосы, подпись стоит под ней.
      padding: const EdgeInsets.fromLTRB(5, 7, 5, 0),
      child: Row(
        children: [
          Expanded(
            // Места каждой подписи столько, сколько в ней букв: ужимаются обе
            // одинаково, а середина под булавкой остаётся свободной.
            flex: math.max(1, label.length),
            child: StickerStripLabel(
              alignment: Alignment.centerLeft,
              text: label,
              style: style,
            ),
          ),
          if (trailingLabel case final trailing?) ...[
            const SizedBox(width: 3),
            Expanded(
              flex: math.max(1, trailing.length),
              child: StickerStripLabel(
                alignment: Alignment.centerRight,
                text: trailing,
                style: style,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
