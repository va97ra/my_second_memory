import 'package:flutter/material.dart';

import '../../../../shared/ui/keycap_picker_sheet.dart';

/// Спрашивает, правится одно вхождение серии или все будущие.
///
/// true — эта и будущие записи, false — только эта, null — человек ушёл, не
/// ответив.
Future<bool?> askEditScope(BuildContext context) {
  final ru = Localizations.localeOf(context).languageCode == 'ru';
  return showKeycapMenu(
    context,
    options: [
      KeycapOption(
        false,
        ru ? 'Редактировать только эту запись' : 'Edit only this record',
        icon: Icons.event_note_rounded,
      ),
      KeycapOption(
        true,
        ru ? 'Эту и будущие записи' : 'This and future records',
        icon: Icons.event_repeat_rounded,
      ),
    ],
  );
}
