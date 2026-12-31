import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../platform/windows/windows_startup_controller.dart';
import '../../../../shared/ui/settings_rows.dart';

/// Запуск вместе с Windows.
///
/// Настройка живёт в реестре, поэтому она читается и пишется с задержкой и
/// может не записаться вовсе: у строки есть и ожидание, и отказ.
class WindowsStartupRow extends ConsumerWidget {
  const WindowsStartupRow(
      {super.key, required this.state, required this.color});

  final AsyncValue<bool> state;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final enabled = state.value;

    return SettingsRow(
      key: const ValueKey('settings_windows_startup'),
      icon: AppIcons.windowsStart,
      color: color,
      title: strings.launchWithWindows,
      toggled: enabled,
      trailing: state.when(
        data: (_) => null,
        loading: () => const SizedBox.square(
          dimension: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        error: (_, __) => const Icon(Icons.refresh_rounded, size: 20),
      ),
      onTap: state.when(
        data: (value) => () => _setEnabled(context, ref, !value),
        loading: () => null,
        error: (_, __) =>
            () => ref.read(windowsStartupControllerProvider.notifier).load(),
      ),
    );
  }

  Future<void> _setEnabled(
    BuildContext context,
    WidgetRef ref,
    bool value,
  ) async {
    final saved = await ref
        .read(windowsStartupControllerProvider.notifier)
        .setEnabled(value);
    if (saved || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppStrings.of(context).launchWithWindowsFailed)),
    );
  }
}
