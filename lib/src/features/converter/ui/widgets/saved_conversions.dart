import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/ui/rows/choice_row.dart';
import '../../../../shared/ui/save_feedback.dart';

import '../../../tool_data/tool_data.dart';
import '../../state/converter_controller.dart';
import 'converter_helpers.dart';

/// Сохранённые расчёты: отсюда их открывают, и сюда же кладут тот, что сейчас
/// на табло.
Future<void> showSavedConversions(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => const SavedConversions(),
    );

class SavedConversions extends ConsumerWidget {
  const SavedConversions({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final state = ref.watch(converterControllerProvider);
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text(
              strings.savedCalculations,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            ...ref.watch(toolDataControllerProvider).when(
                  loading: () =>
                      const [Center(child: CircularProgressIndicator())],
                  error: (error, _) => [Text(error.toString())],
                  data: (snapshot) => _items(context, ref, snapshot),
                ),
            FilledButton.icon(
              key: const ValueKey('converter_save'),
              onPressed: state.typed == null
                  ? null
                  : () => saveConversion(context, ref, state),
              icon: const Icon(Icons.bookmark_add_outlined),
              label: Text(strings.saveCalculation),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _items(
    BuildContext context,
    WidgetRef ref,
    ToolDataSnapshot snapshot,
  ) {
    final strings = AppStrings.of(context);
    final rows = [
      for (final item in snapshot.calculations)
        if (item.payload case final SavedConversionPayload payload)
          Row(
            spacing: 6,
            children: [
              Expanded(
                child: ChoiceRow(
                  selected: false,
                  onTap: () {
                    ref
                        .read(converterControllerProvider.notifier)
                        .load(payload);
                    Navigator.of(context).pop();
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        _summary(payload),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: strings.delete,
                onPressed: () => saveWithFeedback(
                    context,
                    ref
                        .read(toolDataControllerProvider.notifier)
                        .deleteCalculation(item.id)),
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
    ];
    return rows.isEmpty ? [Text(strings.noSavedCalculations)] : rows;
  }

  /// Строка расчёта обозначениями, а не ключами: «1 м → см» вместо
  /// «1 m → cm». Ключ — это то, чем запись хранится, а не то, что читают.
  String _summary(SavedConversionPayload value) {
    final from = unitSymbol(value.category, value.fromUnit);
    final to = unitSymbol(value.category, value.toUnit);
    return '${formatToolNumber(value.value)} $from → $to';
  }
}
