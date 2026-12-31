import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// Лист формы в финансах: заголовок, поля и одна широкая кнопка внизу.
class FinanceSheetForm extends StatefulWidget {
  const FinanceSheetForm({
    required this.title,
    required this.fields,
    required this.onSave,
    this.onDelete,
    super.key,
  });

  final String title;
  final List<Widget> fields;

  /// Сохранить; вызывается, только когда все поля заполнены верно.
  final Future<void> Function() onSave;

  /// Удалить то, что открыто; у нового удалять нечего.
  final Future<void> Function()? onDelete;

  @override
  State<FinanceSheetForm> createState() => _FinanceSheetFormState();
}

class _FinanceSheetFormState extends State<FinanceSheetForm> {
  final _formKey = GlobalKey<FormState>();

  bool _busy = false;
  bool _deleting = false;
  bool _failed = false;

  Future<void> _run(Future<void> Function() action,
      {bool deleting = false}) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _deleting = deleting;
      _failed = false;
    });
    try {
      await action();
    } catch (_) {
      if (mounted) _failed = true;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
        canPop: !_busy,
        child: AbsorbPointer(
            absorbing: _busy,
            child: SafeArea(
              child: KeyboardInsetPadding(
                padding: const EdgeInsets.all(16),
                child: SingleChildScrollView(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                widget.title,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                            if (widget.onDelete case final onDelete?)
                              IconButton(
                                key: const ValueKey('finance_delete'),
                                tooltip: AppStrings.of(context).delete,
                                onPressed: _busy
                                    ? null
                                    : () => _run(onDelete, deleting: true),
                                style: notebookIconButtonStyle(),
                                icon: const Icon(Icons.delete_outline_rounded),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        for (final field in widget.fields) ...[
                          const SizedBox(height: 12),
                          field,
                        ],
                        const SizedBox(height: 16),
                        if (_failed)
                          Semantics(
                            liveRegion: true,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                AppStrings.of(context).saveFailed,
                                style: TextStyle(
                                    color: Theme.of(context).colorScheme.error),
                              ),
                            ),
                          ),
                        FilledButton(
                          onPressed: _busy
                              ? null
                              : () {
                                  if (_formKey.currentState?.validate() ??
                                      false) {
                                    _run(widget.onSave);
                                  }
                                },
                          child: _busy && !_deleting
                              ? const SizedBox.square(
                                  dimension: 20,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2))
                              : Text(AppStrings.of(context).save),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )));
  }
}
