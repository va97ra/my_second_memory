import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../navigation/page_navigation.dart';
import '../../../../shared/state/clock_provider.dart';
import '../../../backup/backup.dart';
import '../../../security/security.dart';
import '../../../sync/sync.dart';
import 'settings_safety_mark.dart';

/// Целы ли данные, одним взглядом: PIN, облако и резервная копия. Нажатие
/// открывает то, на что нажали.
class SettingsSafetyCard extends ConsumerWidget {
  const SettingsSafetyCard({super.key});

  static const _good = AppPalette.income;
  static const _soon = AppPalette.amber;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final now = ref.watch(minuteProvider);
    final hasPin =
        ref.watch(securitySessionProvider.select((state) => state.hasPin));
    final lastBackup = ref.watch(lastBackupProvider);
    // Без адреса облака синхронизации нет вовсе, и показывать нечего.
    final cloud = ref.watch(syncBackendConfigProvider).isConfigured
        ? _cloud(strings, ref, now)
        : null;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          SettingsSafetyMark(
            key: const ValueKey('settings_pin'),
            icon: AppIcons.pin,
            title: 'PIN',
            state: hasPin ? strings.safetyPinOn : strings.safetyPinOff,
            color: hasPin ? _good : null,
            onTap: () => context.openPage('/security'),
          ),
          if (cloud != null)
            SettingsSafetyMark(
              key: const ValueKey('settings_sync'),
              icon: AppIcons.cloud,
              title: strings.safetyCloud,
              state: cloud.$1,
              color: cloud.$2,
              onTap: () => context.openPage('/settings/sync'),
            ),
          SettingsSafetyMark(
            key: const ValueKey('settings_backup'),
            icon: AppIcons.backup,
            title: strings.safetyBackup,
            state: lastBackup == null
                ? strings.safetyBackupCreate
                : strings.timeAgo(lastBackup, now),
            color: lastBackup == null || isBackupStale(lastBackup, now)
                ? _soon
                : _good,
            onTap: () => context.openPage('/settings/backup'),
          ),
        ],
      ),
    );
  }

  (String, Color?) _cloud(AppStrings strings, WidgetRef ref, DateTime now) {
    final status =
        ref.watch(syncControllerProvider.select((state) => state.status));
    final last = ref.watch(lastSyncProvider);
    return switch (status) {
      SyncStatus.syncing => (strings.safetyCloudSyncing, _good),
      SyncStatus.ready => (
          last == null ? strings.safetyPinOn : strings.timeAgo(last, now),
          _good,
        ),
      SyncStatus.needsVault => (strings.safetyCloudVault, _soon),
      SyncStatus.error => (strings.safetyCloudError, AppPalette.expense),
      SyncStatus.loading || SyncStatus.signedOut || SyncStatus.unconfigured => (
          strings.safetyCloudOff,
          null
        ),
    };
  }
}
