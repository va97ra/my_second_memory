import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/bool_setting_controller.dart';
import '../save_feedback.dart';
import 'settings_row.dart';

/// Строка с переключателем, который сам себя помнит.
///
/// Строка знает только провайдер: читать значение и записывать его — дело
/// [BoolSettingController], а не экрана.
class SettingsSwitchRow extends ConsumerWidget {
  const SettingsSwitchRow({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.setting,
    this.enabled = true,
  });

  final IconData icon;
  final Color color;
  final String title;
  final NotifierProvider<BoolSettingController, bool> setting;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(setting);
    return SettingsRow(
      icon: icon,
      color: color,
      title: title,
      toggled: value,
      enabled: enabled,
      onTap: () =>
          saveWithFeedback(context, ref.read(setting.notifier).toggle()),
    );
  }
}
