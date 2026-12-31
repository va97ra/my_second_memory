import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../navigation/page_navigation.dart';
import '../../../../shared/state/error_journal_provider.dart';
import '../../../../shared/ui/settings_rows.dart';
import '../error_journal_action.dart';

/// Архив. Журнал ошибок доступен только в проверочной сборке. PIN, облако и копия — в карточке сверху.
class DataSettingsSection extends ConsumerWidget {
  const DataSettingsSection({super.key});

  static const _color = AppPalette.turquoise;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    return SettingsSection(
      title: strings.settingsData,
      children: [
        SettingsRow(
          icon: AppIcons.archive,
          color: _color,
          title: strings.memoryArchive,
          onTap: () => context.openPage('/memory'),
        ),
        if (diaryDiagnostics)
          SettingsRow(
            key: const ValueKey('settings_error_journal'),
            icon: AppIcons.errorJournal,
            color: _color,
            title: strings.errorJournal,
            note: Text(strings.errorJournalSubtitle),
            trailing: const SizedBox.shrink(),
            onTap: () => saveErrorJournal(context, ref),
          ),
      ],
    );
  }
}
