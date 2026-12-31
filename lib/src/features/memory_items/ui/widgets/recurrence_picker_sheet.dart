import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/keycap_picker_sheet.dart';

/// Ответ на вопрос о повторе.
///
/// Сам объект отличает выбор «не повторять» ([frequency] == null) от ухода без
/// ответа, когда не приходит ничего.
class RecurrenceChoice {
  const RecurrenceChoice(this.frequency);

  final RecurrenceFrequency? frequency;
}

/// Спрашивает, как запись повторяется.
Future<RecurrenceChoice?> askRecurrence(
  BuildContext context, {
  required RecurrenceFrequency? current,
}) {
  final locale = Localizations.localeOf(context).languageCode;
  return showKeycapMenu(
    context,
    options: [
      KeycapOption(
        const RecurrenceChoice(null),
        locale == 'ru' ? 'Не повторять' : 'Do not repeat',
        icon: Icons.event_busy_rounded,
        lit: current == null,
      ),
      for (final frequency in RecurrenceFrequency.values)
        KeycapOption(
          RecurrenceChoice(frequency),
          frequency.label(locale),
          icon: frequency == RecurrenceFrequency.monthly
              ? Icons.sync_rounded
              : Icons.event_repeat_rounded,
          lit: current == frequency,
        ),
    ],
  );
}
