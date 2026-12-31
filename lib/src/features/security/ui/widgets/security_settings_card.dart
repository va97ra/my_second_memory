import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/settings_rows.dart';
import '../../state/security_provider.dart';
import 'pin_field.dart';

/// Настройки защиты: что включено, ниже поле нового PIN.
class SecuritySettingsCard extends StatelessWidget {
  const SecuritySettingsCard({
    super.key,
    this.busy = false,
    this.showProgress = true,
    required this.session,
    required this.pinController,
    required this.message,
    required this.onSavePin,
    required this.onDisablePin,
    required this.onBiometricsChanged,
  });

  final bool busy;
  final bool showProgress;
  final SecuritySessionState session;
  final TextEditingController pinController;
  final String? message;
  final VoidCallback onSavePin;
  final VoidCallback onDisablePin;
  final ValueChanged<bool> onBiometricsChanged;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final biometrics = session.biometricsEnabled;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSection(
          children: [
            SettingsRow(
              key: const ValueKey('security_pin_status'),
              icon: AppIcons.pin,
              color: AppPalette.income,
              title: strings.pinStatus,
              value: session.hasPin ? strings.enabled : strings.disabled,
              lit: session.hasPin,
            ),
            SettingsRow(
              key: const ValueKey('security_biometrics'),
              icon: Icons.fingerprint_rounded,
              color: AppPalette.income,
              title: strings.biometrics,
              // Биометрия отпирает тот же ключ, что и PIN: без PIN отпирать нечего.
              note: session.hasPin ? null : Text(strings.biometricsNeedsPin),
              lit: biometrics,
              toggled: biometrics,
              enabled: !busy && session.hasPin,
              onTap: () => onBiometricsChanged(!biometrics),
            ),
          ],
        ),
        const SizedBox(height: 12),
        NotebookCardSurface(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PinField(
                controller: pinController,
                enabled: !busy,
                onSubmitted: onSavePin,
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: busy ? null : onSavePin,
                icon: const Icon(Icons.lock_rounded),
                label: Text(
                  session.hasPin ? strings.changePin : strings.enablePin,
                ),
              ),
              if (session.hasPin) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: busy ? null : onDisablePin,
                  icon: const Icon(Icons.lock_open_rounded),
                  label: Text(strings.disablePin),
                ),
              ],
              if (busy && showProgress) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(),
              ] else if (message case final text?) ...[
                const SizedBox(height: 10),
                Semantics(
                    liveRegion: true,
                    child: Text(text, textAlign: TextAlign.center)),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
