import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/ui/keycap_picker_sheet.dart';
import '../../state/memory_item_commands.dart';
import '../../../../shared/ui/save_feedback.dart';
import 'delete_scope_sheet.dart';

enum _StickerAction { move, archive, restore, delete }

/// Меню карточки по долгому нажатию. Отметка о выполнении здесь не нужна: для неё
/// квадратик на самой карточке.
Future<void> showMemoryStickerMenu(
  BuildContext context,
  WidgetRef ref,
  MemoryItem item,
) async {
  final strings = AppStrings.of(context);
  final action = await showKeycapMenu(
    context,
    options: [
      if (item.isArchived)
        KeycapOption(
          _StickerAction.restore,
          strings.restoreRecord,
          icon: Icons.unarchive_rounded,
          key: ValueKey('sticker_restore_${item.id}'),
        )
      else ...[
        if (!item.isUndated)
          KeycapOption(
            _StickerAction.move,
            strings.moveToDay,
            icon: Icons.event_rounded,
            key: ValueKey('sticker_move_${item.id}'),
          ),
        KeycapOption(
          _StickerAction.archive,
          strings.archiveRecord,
          icon: Icons.archive_rounded,
          key: ValueKey('sticker_archive_${item.id}'),
        ),
        KeycapOption(
          _StickerAction.delete,
          strings.delete,
          icon: Icons.delete_rounded,
          danger: true,
          key: ValueKey('sticker_delete_${item.id}'),
        ),
      ],
    ],
  );
  if (action == null || !context.mounted) return;

  switch (action) {
    case _StickerAction.move:
      final picked = await showDatePicker(
        context: context,
        initialDate: item.memoryDate,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
      );
      if (picked != null && context.mounted) {
        await saveWithFeedback(context, moveMemoryToDay(ref, item, picked));
      }
    case _StickerAction.restore:
      await saveWithFeedback(context, restoreMemory(ref, item));
    case _StickerAction.archive:
      await saveWithFeedback(context, archiveMemory(ref, item));
    case _StickerAction.delete:
      final scope = await askMemoryDelete(context, item);
      if (scope != null && context.mounted) {
        PressFeedbackScope.of(context)?.press(PressFeel.discard);
        await saveWithFeedback(context, deleteMemory(ref, item, scope));
      }
  }
}
