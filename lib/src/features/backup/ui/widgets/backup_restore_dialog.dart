import 'package:ez_core/ez_core.dart';
import 'package:ez_data/ez_data.dart';
import 'package:flutter/material.dart';

/// Показывает содержимое уже открытого файла. В заголовок не попадают
/// названия записей, пароли и другие личные данные.
class BackupRestoreDialog extends StatefulWidget {
  const BackupRestoreDialog({required this.preview, super.key});

  final BackupPreview preview;

  @override
  State<BackupRestoreDialog> createState() => _BackupRestoreDialogState();
}

class _BackupRestoreDialogState extends State<BackupRestoreDialog> {
  bool _clearConfirmed = false;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final preview = widget.preview;
    final theme = Theme.of(context);
    final empty = preview.counts.isEmpty;
    final removes = preview.removed.isNotEmpty;
    final needsConfirmation = empty || removes || preview.missingMedia;
    final errorStyle =
        theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.error);
    String label(BackupSection section) => switch (section) {
          BackupSection.memories => strings.allRecords,
          BackupSection.series => strings.backupRecurring,
          BackupSection.exceptions => strings.backupExceptions,
          BackupSection.shifts => strings.shiftSchedules,
          BackupSection.finances => strings.finance,
          BackupSection.budgets => strings.budgets,
          BackupSection.shopping => strings.shopping,
          BackupSection.hidden => strings.backupHidden,
          BackupSection.accounts => strings.accounts,
          BackupSection.calculations => strings.savedCalculations,
          BackupSection.media => strings.backupAttachments,
        };
    Iterable<Widget> rows(Map<BackupSection, int> values) sync* {
      for (final entry in values.entries) {
        yield Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: MergeSemantics(
            child: Row(children: [
              Expanded(child: Text(label(entry.key))),
              const SizedBox(width: 12),
              Text(entry.value.toString(), style: theme.textTheme.titleMedium),
            ]),
          ),
        );
      }
    }

    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      title: Text(strings.restoreBackupQuestion),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ...rows(preview.counts),
          if (!empty) const Divider(),
          if (removes) ...[
            Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(strings.backupRemoved, style: errorStyle)),
            ...rows(preview.removed),
          ],
          if (preview.missingMedia)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(strings.backupMissingAttachments,
                  style: TextStyle(color: theme.colorScheme.error)),
            ),
          Text(empty
              ? strings.emptyBackupWarning
              : strings.restoreBackupWarning),
          if (needsConfirmation)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(empty
                  ? strings.backupConfirmEmpty
                  : removes
                      ? strings.backupConfirmRemoval
                      : strings.backupConfirmMissingMedia),
              value: _clearConfirmed,
              onChanged: (value) =>
                  setState(() => _clearConfirmed = value == true),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: needsConfirmation && !_clearConfirmed
              ? null
              : () => Navigator.of(context).pop(true),
          child: Text(strings.replaceDiary),
        ),
      ],
    );
  }
}
