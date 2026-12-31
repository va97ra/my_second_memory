import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/ui/settings_rows.dart';
import '../../state/app_links.dart';
import 'windows_release_dialog.dart';

/// Приложение снаружи: страница в RuStore, где ставят оценку, и установщик
/// для Windows на GitHub. На самой Windows звать за ним незачем.
class AppLinksSection extends ConsumerWidget {
  const AppLinksSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final onWindows =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;
    return SettingsSection(
      children: [
        SettingsRow(
          key: const ValueKey('settings_rate_app'),
          icon: AppIcons.rate,
          color: AppPalette.amber,
          title: strings.rateInStore,
          note: Text(strings.rateInStoreNote),
          onTap: () async {
            final opened =
                await ref.read(appLinksProvider).open(AppLinks.store);
            if (!opened && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(strings.openLinkFailed)),
              );
            }
          },
        ),
        if (!onWindows)
          SettingsRow(
            key: const ValueKey('settings_windows_version'),
            icon: AppIcons.computer,
            color: AppPalette.cyan,
            title: strings.windowsVersion,
            note: Text(strings.windowsVersionNote),
            onTap: () => showDialog<void>(
              context: context,
              builder: (_) => const WindowsReleaseDialog(),
            ),
          ),
      ],
    );
  }
}
