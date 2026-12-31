import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/memory_card/memory_card_attachment_icons.dart';
import '../../../../shared/ui/memory_card/memory_card_labels.dart';
import '../../../../shared/ui/memory_card/memory_fitted_text.dart';
import '../../../../shared/ui/memory_card/memory_item_presentation.dart';
import '../../state/memory_amount.dart';
import 'memory_sticker_done_box.dart';

/// Текст записи на столько строк, сколько влезает, и ряд её вложений.
class MemoryStickerContent extends StatelessWidget {
  const MemoryStickerContent({super.key, required this.item});

  final MemoryItem item;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final style = AppContentTypography.of(context).apply(
      Theme.of(context).textTheme.bodySmall?.copyWith(
            color: memoryTitleColor(colors, item),
            fontWeight: FontWeight.w600,
            height: 1.2,
          ),
      manropeWeight: FontWeight.w600,
    );
    final hasAudio = item.voiceNotes.isNotEmpty;
    final hasIcons =
        hasAudio || item.imagePaths.isNotEmpty || item.hasActiveReminder;
    final detail = switch (item.type) {
      MemoryType.payment when item.amountMinor != null =>
        AppStrings.of(context).money(formatAmount(item.amountMinor), 'RUB'),
      MemoryType.birthday when item.birthYear != null =>
        memoryAgeLabel(context, item),
      _ => null,
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: MemoryFittedText(item: item, style: style),
          ),
          // Слово на печати читается, только пока на него не заходит текст.
          if (item.isDone) const Spacer(flex: 2),
          if (detail != null && hasIcons)
            SizedBox(height: 16, child: _detail(context, detail)),
          SizedBox(
            height: MemoryStickerDoneBox.boxSize,
            child: Padding(
              padding: const EdgeInsets.only(right: 28),
              child: hasIcons
                  ? FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: MemoryCardAttachmentIcons(
                        imageCount: item.imagePaths.length,
                        hasAudio: hasAudio,
                        hasReminder: item.hasActiveReminder,
                      ),
                    )
                  : detail == null
                      ? null
                      : _detail(context, detail),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detail(BuildContext context, String label) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          label,
          maxLines: 1,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: memoryTitleColor(Theme.of(context).colorScheme, item),
                fontWeight: FontWeight.w800,
              ),
        ),
      );
}
