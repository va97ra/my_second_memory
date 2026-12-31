import 'package:ez_core/ez_core.dart';
import 'package:flutter/material.dart';

import 'security_card.dart';
import 'security_card_title.dart';
import 'security_error_text.dart';
import 'security_primary_button.dart';

/// Разблокировка отпечатком или лицом, с переходом на PIN.
class BiometricUnlockCard extends StatefulWidget {
  const BiometricUnlockCard({
    super.key,
    required this.busy,
    required this.error,
    required this.onUnlock,
    required this.onShowPin,
  });

  final bool busy;
  final String? error;
  final VoidCallback onUnlock;
  final VoidCallback onShowPin;

  @override
  State<BiometricUnlockCard> createState() => _BiometricUnlockCardState();
}

class _BiometricUnlockCardState extends State<BiometricUnlockCard> {
  @override
  void initState() {
    super.initState();
    // Один запрос при показе. После отмены повторяет только сам пользователь.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !widget.busy) widget.onUnlock();
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    return SecurityCard(
      children: [
        SecurityCardTitle(
          icon: Icons.fingerprint_rounded,
          title: strings.appTitle,
          iconSize: 52,
          large: true,
        ),
        const SizedBox(height: 18),
        if (widget.error case final error?) ...[
          SecurityErrorText(error),
          const SizedBox(height: 16),
          SecurityPrimaryButton(
            busy: widget.busy,
            icon: Icons.refresh_rounded,
            label: strings.retry,
            onPressed: widget.onUnlock,
          ),
          const SizedBox(height: 8),
        ] else ...[
          Text(strings.confirmSignIn, textAlign: TextAlign.center),
          const SizedBox(height: 16),
        ],
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: widget.busy ? null : widget.onShowPin,
            icon: const Icon(Icons.password_rounded),
            label: Text(strings.unlockWithPin),
          ),
        ),
      ],
    );
  }
}
