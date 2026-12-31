import 'package:ez_core/ez_core.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/keycap_picker_sheet.dart';

/// Что можно сделать с графиком: то же нижнее меню, что у записей.
Future<void> showShiftScheduleMenu(
  BuildContext context, {
  required VoidCallback onEdit,
  required VoidCallback onDelete,
}) async {
  final strings = AppStrings.of(context);
  final action = await showKeycapMenu<VoidCallback>(
    context,
    options: [
      KeycapOption(
        onEdit,
        strings.editShiftSchedule,
        icon: Icons.edit_rounded,
        key: const ValueKey('shift_schedule_menu_edit'),
      ),
      KeycapOption(
        onDelete,
        strings.delete,
        icon: Icons.delete_rounded,
        danger: true,
        key: const ValueKey('shift_schedule_menu_delete'),
      ),
    ],
  );
  action?.call();
}
