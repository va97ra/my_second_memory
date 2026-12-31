import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import '../memory_copy_strings.dart';
import 'multi_date_calendar.dart';

/// Даты остаются отмеченными до успешной записи всей пачки.
class MultiDatePickerSheet extends StatefulWidget {
  const MultiDatePickerSheet({
    super.key,
    required this.sourceDate,
    required this.save,
  });

  final DateTime sourceDate;
  final Future<int> Function(List<DateTime>) save;

  @override
  State<MultiDatePickerSheet> createState() => _MultiDatePickerSheetState();
}

class _MultiDatePickerSheetState extends State<MultiDatePickerSheet> {
  final Set<int> _selected = {};
  bool _saving = false;
  bool _failed = false;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return PopScope<int>(
      canPop: !_saving,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  child: AbsorbPointer(
                    absorbing: _saving,
                    child: MultiDateCalendar(
                      sourceDate: widget.sourceDate,
                      selected: _selected,
                      onToggle: _toggle,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (_failed)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    strings.copyFailed,
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _saving || _selected.isEmpty ? null : _confirm,
                  icon: _saving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.copy_all_rounded),
                  label: Text(strings.createCopies(_selected.length),
                      textAlign: TextAlign.center),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _toggle(int key) {
    if (_saving) return;
    setState(() {
      _failed = false;
      if (!_selected.add(key)) _selected.remove(key);
    });
  }

  Future<void> _confirm() async {
    if (_saving || _selected.isEmpty) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    final int count;
    try {
      count = await widget.save(_selected.map(dateFromKey).toList()..sort());
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = true;
        });
      }
      return;
    }
    if (mounted) Navigator.of(context).pop(count);
  }
}
