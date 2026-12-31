import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/screen_chrome.dart';
import '../../state/memory_editor_controller.dart';
import '../../../../shared/ui/memory_card/memory_item_presentation.dart';
import 'memory_editor_menu.dart';
import 'memory_save_status.dart';
import 'type_picker_sheet.dart';

/// Шапка редактора: что правят, как идёт сохранение и меню записи.
class MemoryEditorAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const MemoryEditorAppBar({
    super.key,
    required this.controller,
    required this.item,
    required this.onBack,
    required this.onAction,
    required this.dateText,
    required this.timeText,
    required this.reminderEnabled,
    required this.showDateAndTime,
    required this.onTypeChanged,
  });

  final MemoryEditorController controller;

  /// Запись, которую правят, или null у ещё не сохранённого черновика.
  final MemoryItem? item;

  final VoidCallback onBack;
  final ValueChanged<MemoryEditorAction> onAction;

  /// Дата видна в черновике, изменить дату и время можно через меню.
  final String dateText;
  final String? timeText;
  final bool reminderEnabled;

  /// См. [MemoryEditorMenu.showDateAndTime].
  final bool showDateAndTime;

  final ValueChanged<MemoryType> onTypeChanged;

  bool get isUndated => controller.form.isUndated;
  bool get hasItem => item != null;

  @override
  Size get preferredSize => const Size.fromHeight(notebookHeaderHeight);

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    return AppPageAppBar(
      onBack: onBack,
      hint: strings.recordPageHint,
      title: Text(
        _title(strings),
        key: const ValueKey('memory_editor_title'),
      ),
      live: MemorySaveStatus(
        draftLabel: hasItem ? null : (isUndated ? strings.noDate : dateText),
        isSaving: controller.isSaving,
        hasError: controller.hasSaveError,
      ),
      actions: [
        // Вид записи — кнопкой, а не строкой формы: он у записи один и
        // меняется редко, а место занимал постоянно. У записки вид тоже
        // есть и виден в ленте, поэтому кнопка нужна и ей.
        IconButton(
          key: const ValueKey('memory_type_picker'),
          tooltip: strings.recordType,
          iconSize: 22,
          style: notebookIconButtonStyle(),
          onPressed: () => _pickType(context),
          icon: Icon(
            memoryTypeIcon(controller.form.type),
            color: memoryTypeColor(
                AppThemeColors.of(context), controller.form.type),
          ),
        ),
        // У новой записки нечего ни повторять, ни удалять: меню ей незачем.
        if (!isUndated || hasItem)
          MemoryEditorMenu(
            isUndated: isUndated,
            hasItem: hasItem,
            hasSeries: item?.seriesId != null,
            hasRecurrence: controller.form.recurrenceFrequency != null,
            dateText: dateText,
            timeText: timeText,
            reminderEnabled: reminderEnabled,
            showDateAndTime: showDateAndTime,
            onSelected: onAction,
          ),
      ],
    );
  }

  Future<void> _pickType(BuildContext context) async {
    final selected = await showMemoryTypePicker(
      context,
      selected: controller.form.type,
    );
    if (selected != null) onTypeChanged(selected);
  }

  /// Заголовок называет вещь, а не действие.
  ///
  /// «Редактировать запись» не помещалось между клавишами и обрезалось, а
  /// новизна записи и так видна: под заголовком стоит подпись о сохранении,
  /// и у несохранённой она другая.
  String _title(AppStrings strings) =>
      isUndated ? strings.noteCard : strings.description;
}
