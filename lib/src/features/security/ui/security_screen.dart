import 'package:ez_core/ez_core.dart';
import 'package:ez_data/ez_data.dart' show ErrorArea;
import '../../../shared/state/error_journal_provider.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_diary_operations.dart';
import '../../../app/settings_task.dart';
import '../../../shared/ui/memory_card/sticker_paper.dart';
import '../../../shared/ui/screen_chrome.dart';
import '../state/security_provider.dart';
import 'security_actions.dart';
import 'widgets/security_settings_card.dart';

/// PIN и биометрия: чем закрыты данные приложения.
class SecurityScreen extends ConsumerStatefulWidget {
  const SecurityScreen({super.key});

  @override
  ConsumerState<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends ConsumerState<SecurityScreen> {
  final _pinController = TextEditingController();
  String? _message;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    final busy = ref.watch(settingsTaskProvider);
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppPageAppBar(
          fallbackLocation: '/settings',
          hint: strings.securityPageHint,
          title: Text(strings.pinSecurity),
        ),
        body: WarmGradientBackground(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              StickerPaper.gridEdge,
              8,
              StickerPaper.gridEdge,
              24,
            ),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: SecuritySettingsCard(
                    session: ref.watch(securitySessionProvider),
                    pinController: _pinController,
                    message: _message,
                    busy: busy,
                    showProgress: ModalRoute.isCurrentOf(context) == true &&
                        !ref.watch(localDiaryOperationsProvider),
                    onSavePin: _savePin,
                    onDisablePin: _disablePin,
                    onBiometricsChanged: _setBiometricsEnabled,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  SecurityActions get _actions => SecurityActions(context: context, ref: ref);

  void _savePin() {
    if (ref.read(settingsTaskProvider)) return;
    final pin = _pinController.text.trim();
    if (pin.isEmpty) {
      setState(() => _message = AppStrings.of(context).enterPin);
      return;
    }
    _pinController.clear();
    _run(() => _actions.savePin(pin));
  }

  Future<void> _disablePin() => _run(_actions.disablePin);

  Future<void> _setBiometricsEnabled(bool value) =>
      _run(() => _actions.setBiometricsEnabled(value));

  Future<void> _run(Future<String?> Function() action) =>
      ref.read(settingsTaskProvider.notifier).run(() async {
        FocusScope.of(context).unfocus();
        setState(() => _message = null);
        final journal = ref.read(errorJournalProvider);
        String? result;
        try {
          result = await action();
        } on Object catch (error, stack) {
          journal?.capture(ErrorArea.security, error, stack);
          if (mounted) result = AppStrings.of(context).securityChangeFailed;
        }
        if (mounted) setState(() => _message = result);
      });
}
