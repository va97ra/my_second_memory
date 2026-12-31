import 'package:ez_core/ez_core.dart';
import 'package:flutter/material.dart';

/// В браузере даже отмена диалога скачивания выглядит как успешная запись.
/// Отметку в настройках обновляем только по подтверждению пользователя.
Future<bool> confirmBackupDownload(
    BuildContext context, String fileName) async {
  final strings = AppStrings.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text(strings.backupDownloadTitle),
      content: Text(strings.checkBrowserDownloads(fileName)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(strings.backupDownloadDismiss),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(strings.backupDownloadConfirmed),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
