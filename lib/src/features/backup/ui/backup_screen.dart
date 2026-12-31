import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_diary_operations.dart';
import '../../../app/settings_task.dart';
import '../../../shared/ui/screen_chrome.dart';
import 'backup_actions.dart';
import 'widgets/backup_action_button.dart';

/// Резервная копия: снять архив или восстановить данные из него.
class BackupScreen extends ConsumerWidget {
  const BackupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final busy = ref.watch(settingsTaskProvider);

    // Диалоги пароля и подтверждения ждут человека. При работе с самим
    // дневником общий индикатор уже показывается поверх всех страниц.
    final showProgress = busy &&
        ModalRoute.isCurrentOf(context) == true &&
        !ref.watch(localDiaryOperationsProvider);
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppPageAppBar(
          fallbackLocation: '/settings',
          hint: strings.backupPageHint,
          title: Text(strings.backup),
        ),
        body: WarmGradientBackground(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: _card(context, ref, strings, busy, showProgress),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(BuildContext context, WidgetRef ref, AppStrings strings,
      bool busy, bool showProgress) {
    final actions = BackupActions(context: context, ref: ref);
    VoidCallback? handle(Future<void> Function() run) =>
        busy ? null : () => ref.read(settingsTaskProvider.notifier).run(run);
    final colors = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BackupActionButton(
              icon: AppIcons.backup,
              color: colors.primary,
              title: strings.exportBackup,
              onPressed: handle(actions.export),
            ),
            SizedBox(
              height: 10,
              child: showProgress
                  ? Center(
                      child: LinearProgressIndicator(
                          semanticsLabel: strings.saving))
                  : null,
            ),
            BackupActionButton(
              icon: Icons.restore_page_rounded,
              color: AppPalette.success,
              title: strings.importBackup,
              onPressed: handle(actions.import),
            ),
          ],
        ),
      ),
    );
  }
}
