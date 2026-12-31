import 'package:ez_core/ez_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/security_provider.dart';
import 'widgets/current_pin_dialog.dart';

/// Включение и отключение PIN.
///
/// За перенос и повторное чтение отвечает сеанс, даже если экран закрыт.
class SecurityActions {
  const SecurityActions({required this.context, required this.ref});

  final BuildContext context;
  final WidgetRef ref;

  /// При смене PIN ключ данных остаётся прежним. Перенос требуется
  /// только при первом включении защиты для открытого дневника.
  Future<String?> savePin(String pin) async {
    if (pin.isEmpty) return null;
    final session = ref.read(securitySessionProvider.notifier);
    await session.setPin(pin);
    return context.mounted ? AppStrings.of(context).pinSaved : null;
  }

  /// Снимает PIN, расшифровав данные обратно. Спрашивает подтверждение и сам
  /// PIN: без него расшифровать нечем.
  Future<String?> disablePin() async {
    final strings = AppStrings.of(context);
    if (!await _confirmDisable(strings)) return null;
    if (!context.mounted) return null;

    final pin = await askCurrentPin(context);
    if (pin == null || pin.isEmpty) return null;

    if (!context.mounted) return null;
    final session = ref.read(securitySessionProvider.notifier);
    if (!await session.disablePin(pin)) {
      final wait = await session.pinRetryDelay();
      return wait == null ? strings.wrongPin : strings.pinLockedFor(wait);
    }
    return strings.pinDisabled;
  }

  Future<bool> _confirmDisable(AppStrings strings) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(strings.disablePin),
        content: Text(strings.disablePinWarning),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(strings.disablePin),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<String?> setBiometricsEnabled(bool value) async {
    final ok = await ref
        .read(securitySessionProvider.notifier)
        .setBiometricsEnabled(value);
    if (!context.mounted) return null;
    final strings = AppStrings.of(context);
    return ok ? strings.saved : strings.biometricsUnavailable;
  }
}
