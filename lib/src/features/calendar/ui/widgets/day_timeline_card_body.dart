import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/memory_card/memory_card_attachment_icons.dart';
import '../../../../shared/ui/memory_card/memory_card_image_thumbnail.dart';
import '../../../../shared/ui/memory_card/memory_item_presentation.dart';
import '../../../../shared/ui/memory_card/memory_seal.dart';
import '../../../../shared/ui/memory_card/record_page_text.dart';
import '../../../../shared/ui/memory_card/ruled_miniature.dart';
import '../../../../shared/ui/styled_text_span.dart';
import 'day_timeline_geometry.dart';

/// Содержимое записи на шкале: её страница в миниатюре, фотографии и значки.
class DayTimelineCardBody extends StatelessWidget {
  const DayTimelineCardBody({
    super.key,
    required this.item,
    required this.height,
  });

  final MemoryItem item;

  /// Высота таблички сейчас: пока её тянут, она не та, что у записи.
  final double height;

  static const _sealWidth = 62.0;

  TextSpan _words(TextStyle page) {
    final (:title, :body) = recordWords(item);
    return TextSpan(
      style: page,
      children: [
        if (title.isNotEmpty)
          TextSpan(
            text: body.plain.isEmpty ? title : '$title\n',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        if (body.plain.isNotEmpty) styledTextSpan(body, page),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final short = height < dayTimelineHourHeight / 2;
    // Миниатюра просит высоты: на четверти часа ей не поместиться, там
    // о фотографии говорит значок.
    final tall = height >= 2 * dayTimelineHourHeight / 3;
    final hasImages = item.imagePaths.isNotEmpty;

    return Padding(
      padding: EdgeInsets.fromLTRB(7, short ? 0 : 4, 7, short ? 0 : 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (tall && hasImages) ...[
            SizedBox(
              height: 44,
              child: MemoryCardImageThumbnail(paths: item.imagePaths),
            ),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: RuledMiniature(
              text: _words,
              ink: memoryTitleColor(Theme.of(context).colorScheme, item),
            ),
          ),
          if (!(tall && hasImages) ||
              item.voiceNotes.isNotEmpty ||
              item.hasActiveReminder) ...[
            const SizedBox(width: 4),
            MemoryCardAttachmentIcons(
              imageCount: tall && hasImages ? 0 : item.imagePaths.length,
              hasAudio: item.voiceNotes.isNotEmpty,
              hasReminder: item.hasActiveReminder,
            ),
          ],
          // У печати своё место: слова под неё не заходят.
          if (item.isDone && tall)
            SizedBox(
              width: _sealWidth,
              child: MemorySeal(item: item, alignment: Alignment.center),
            ),
        ],
      ),
    );
  }
}
