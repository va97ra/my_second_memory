import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../navigation/page_navigation.dart';
import '../../../shared/ui/record_loading_view.dart';
import '../../../shared/ui/screen_chrome.dart';
import '../state/account_form.dart';
import '../state/accounts_controller.dart';
import 'widgets/account_editor_fields.dart';
import 'widgets/account_tint.dart';

/// Окно создания и правки аккаунта, на весь экран.
///
/// Получает идентификатор и читает аккаунт сам. Без идентификатора — новый.
class AccountEditorScreen extends ConsumerStatefulWidget {
  const AccountEditorScreen({super.key, this.accountId});

  final String? accountId;

  @override
  ConsumerState<AccountEditorScreen> createState() =>
      _AccountEditorScreenState();
}

class _AccountEditorScreenState extends ConsumerState<AccountEditorScreen> {
  final _service = TextEditingController();
  final _login = TextEditingController();
  final _password = TextEditingController();
  final _email = TextEditingController();
  final _website = TextEditingController();
  final _note = TextEditingController();
  bool _showPassword = false;
  bool _initialized = false;
  bool _saving = false;
  bool _failed = false;

  @override
  void dispose() {
    _service.dispose();
    _login.dispose();
    _password.dispose();
    _email.dispose();
    _website.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final id = widget.accountId;
    final isNew = id == null;
    final loadState = id == null ? null : ref.watch(accountsLoadProvider);
    final existing = id == null ? null : ref.watch(accountByIdProvider(id));
    final loading = recordLoadingView(
      context,
      load: loadState,
      found: existing != null,
    );
    if (loading != null) return loading;
    if (!_initialized) {
      _initialized = true;
      if (existing != null) {
        _service.text = existing.serviceName;
        _login.text = existing.login;
        _password.text = existing.password;
        _email.text = existing.email;
        _website.text = existing.website;
        _note.text = existing.note;
      }
    }

    return Scaffold(
      body: WarmGradientBackground(
        child: Column(
          children: [
            MainPageHeader(
              title: isNew ? strings.addAccount : strings.editAccount,
              backLocation: '/tools/accounts',
              actions: [
                if (!isNew)
                  IconButton(
                    key: const ValueKey('account_delete'),
                    tooltip: strings.delete,
                    onPressed: _saving ? null : _delete,
                    icon: const Icon(Icons.delete_rounded, size: 22),
                    style: notebookIconButtonStyle(),
                  ),
              ],
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                child: WritingPaper(
                  child: ClipRRect(
                    borderRadius: paperRadius,
                    child: AccountEditorFields(
                      accent: accountTintAccent(existing?.tintHue),
                      service: _service,
                      login: _login,
                      email: _email,
                      password: _password,
                      website: _website,
                      note: _note,
                      showPassword: _showPassword,
                      onTogglePassword: () =>
                          setState(() => _showPassword = !_showPassword),
                    ),
                  ),
                ),
              ),
            ),
            if (_failed)
              Semantics(
                liveRegion: true,
                child: Text(strings.saveFailed,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
            SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  key: const ValueKey('account_save'),
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.save_rounded),
                  label: Text(strings.save),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (_saving) return;
    final id = widget.accountId;
    final existing = id == null ? null : ref.read(accountByIdProvider(id));
    if (id != null && existing == null) {
      setState(() => _failed = true);
      return;
    }
    final account = accountFromForm(
      existing: existing,
      serviceName: _service.text,
      login: _login.text,
      password: _password.text,
      email: _email.text,
      website: _website.text,
      note: _note.text,
      now: DateTime.now(),
    );

    final controller = ref.read(accountsControllerProvider.notifier);
    await _commit(() => existing == null
        ? controller.add(account)
        : controller.update(account));
  }

  Future<void> _commit(Future<void> Function() save) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await save();
    } catch (_) {
      if (mounted) _failed = true;
      return;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      await context.closePage();
    }
  }

  /// Пароль может не храниться больше нигде, а удаление разъезжается по всем
  /// устройствам. Поэтому корзина спрашивает — тем же диалогом, что и операции.
  Future<void> _delete() async {
    final strings = AppStrings.of(context);
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(strings.deleteAccountQuestion),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(strings.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(strings.delete),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed || !mounted) return;
    PressFeedbackScope.of(context)?.press(PressFeel.discard);
    await _commit(() => ref
        .read(accountsControllerProvider.notifier)
        .delete(widget.accountId!));
  }
}
