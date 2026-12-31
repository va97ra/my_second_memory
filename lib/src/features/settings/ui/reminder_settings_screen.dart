import 'package:ez_core/ez_core.dart';
import 'package:ez_data/ez_data.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/state/notification_providers.dart';
import '../../../shared/ui/memory_card/sticker_paper.dart';
import '../../../shared/ui/screen_chrome.dart';
import '../state/reminder_status.dart';
import 'widgets/reminder_access_rows.dart';
import 'widgets/reminder_times.dart';

class ReminderSettingsScreen extends ConsumerStatefulWidget {
  const ReminderSettingsScreen({super.key});

  @override
  ConsumerState<ReminderSettingsScreen> createState() =>
      _ReminderSettingsScreenState();
}

class _ReminderSettingsScreenState
    extends ConsumerState<ReminderSettingsScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
        onResume: () => ref.invalidate(reminderStatusProvider));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _check() {
    ref.invalidate(reminderScheduleCheckProvider);
    ref.invalidate(reminderStatusProvider);
  }

  Future<void> _open(ReminderStatus status, ReminderSetting target) async {
    final access = ref.read(reminderAccessProvider);
    if (access == null) return;
    try {
      if (await access.openSetting(target, channel: status.channel)) return;
    } catch (_) {
      // Android может не предоставить экран, в том числе после обновления ОС.
    }
    if (!mounted || ModalRoute.of(context)?.isCurrent == false) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
          SnackBar(content: Text(AppStrings.of(context).alarmOpenError)));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final status = ref.watch(reminderStatusProvider);
    final supported = ref.watch(reminderAccessProvider) != null;
    return Scaffold(
      appBar: AppPageAppBar(
        fallbackLocation: '/settings',
        title: Text(strings.alarmSettingsTitle),
        hint: supported ? strings.alarmPageHint : null,
        last: !supported
            ? null
            : IconButton(
                tooltip: strings.alarmCheck,
                onPressed: status.isLoading ? null : _check,
                icon: const Icon(Icons.refresh_rounded),
                style: sectionIconButtonStyle(context),
              ),
      ),
      body: WarmGradientBackground(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              StickerPaper.gridEdge, 8, StickerPaper.gridEdge, 24),
          children: [
            PageColumn(
              child: status.when(
                skipLoadingOnReload: true,
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => AppEmptyState(
                  icon: Icons.alarm_off_rounded,
                  title: strings.alarmCheckError,
                  actionLabel: strings.retry,
                  onAction: _check,
                ),
                data: (value) => value == null
                    ? AppEmptyState(
                        icon: Icons.alarm_rounded,
                        title: strings.androidOnlyReminder)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                            ReminderTimes(value),
                            ReminderAccessRows(value,
                                open: (target) => _open(value, target)),
                          ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
