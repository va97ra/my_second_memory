import 'package:ez_core/ez_core.dart';
import 'package:flutter/material.dart';

import '../memory_copy_strings.dart';

import '../../../../shared/ui/keycap_picker_sheet.dart';

/// Что можно сделать с записью из меню редактора.
enum MemoryEditorAction {
  date,
  time,
  clearTime,
  reminder,
  repeat,
  duplicate,
  applyToFuture,
  delete,
}

/// Меню редактора: когда запись стоит, как повторяется и что с ней делать.
///
/// Дата и время живут здесь, а не строкой на экране: со шкалы дня они уже
/// проставлены, а править их нужно редко.
///
/// Состав зависит от записи: у записки нет ни дат, ни серии, поэтому ей
/// остаётся только удаление.
class MemoryEditorMenu extends StatelessWidget {
  const MemoryEditorMenu({
    super.key,
    required this.isUndated,
    required this.hasItem,
    required this.hasSeries,
    required this.hasRecurrence,
    required this.dateText,
    required this.timeText,
    required this.reminderEnabled,
    required this.showDateAndTime,
    required this.onSelected,
  });

  final bool isUndated;
  final bool hasItem;
  final bool hasSeries;
  final bool hasRecurrence;

  /// Дата и время показываются прямо в пунктах: иначе, спрятав панель, мы
  /// спрятали бы и то, на какое число запись стоит.
  final String dateText;
  final String? timeText;

  /// Напоминание заведено: его клавиша в меню горит.
  final bool reminderEnabled;

  /// Показывать ли дату и время в меню.
  ///
  /// У записи с календаря они выбраны рамкой на шкале дня, и повторять их
  /// здесь незачем. Выключатель оставлен, чтобы вернуть их там, где рамки
  /// нет и время задать больше нечем.
  final bool showDateAndTime;

  final ValueChanged<MemoryEditorAction> onSelected;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final ru = Localizations.localeOf(context).languageCode == 'ru';

    return IconButton(
      key: const ValueKey('memory_editor_menu'),
      tooltip: isUndated
          ? strings.delete
          : ru
              ? 'Когда и что с записью'
              : 'When and what to do',
      icon: Icon(
        Icons.settings_rounded,
        color: hasRecurrence ? Theme.of(context).colorScheme.primary : null,
      ),
      onPressed: () async {
        final action =
            await showKeycapMenu(context, options: _options(strings, ru));
        if (action != null) onSelected(action);
      },
    );
  }

  List<KeycapOption<MemoryEditorAction>> _options(
    AppStrings strings,
    bool ru,
  ) =>
      [
        if (!isUndated && showDateAndTime) ...[
          KeycapOption(
            MemoryEditorAction.date,
            strings.date,
            icon: Icons.event_rounded,
            detail: dateText,
          ),
          KeycapOption(
            MemoryEditorAction.time,
            strings.time,
            icon: Icons.schedule_rounded,
            detail: timeText ?? strings.timeNotSet,
          ),
          if (timeText != null)
            KeycapOption(
              MemoryEditorAction.clearTime,
              ru ? 'Убрать время' : 'Clear time',
              icon: Icons.timer_off_rounded,
            ),
        ],
        // Напоминание живёт отдельным пунктом, а не внутри времени: время
        // выбирают рамкой на шкале, а напомнить о деле нужно всё равно.
        if (!isUndated) ...[
          KeycapOption(
            MemoryEditorAction.reminder,
            ru ? 'Напоминание' : 'Reminder',
            icon: reminderEnabled
                ? Icons.notifications_active_rounded
                : Icons.notifications_none_rounded,
            lit: reminderEnabled,
          ),
          KeycapOption(
            MemoryEditorAction.repeat,
            ru ? 'Настроить повтор' : 'Set recurrence',
            icon: Icons.event_repeat_rounded,
            lit: hasRecurrence,
          ),
        ],
        if (!isUndated && hasItem)
          KeycapOption(
            MemoryEditorAction.duplicate,
            strings.duplicateToDates,
            icon: Icons.content_copy_rounded,
          ),
        if (!isUndated && hasSeries)
          KeycapOption(
            MemoryEditorAction.applyToFuture,
            ru ? 'Применить к будущим' : 'Apply to future',
            icon: Icons.update_rounded,
          ),
        if (hasItem)
          KeycapOption(
            MemoryEditorAction.delete,
            strings.delete,
            icon: Icons.delete_rounded,
            danger: true,
          ),
      ];
}
