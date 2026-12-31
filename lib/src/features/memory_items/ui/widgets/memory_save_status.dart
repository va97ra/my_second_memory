import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// До первой записи показываем выбранный день. У записки даты нет.
class MemorySaveStatus extends StatelessWidget {
  const MemorySaveStatus({
    super.key,
    required this.draftLabel,
    required this.isSaving,
    required this.hasError,
  });

  final String? draftLabel;
  final bool isSaving;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = Theme.of(context).colorScheme;
    final (label, ink) = switch ((hasError, isSaving, draftLabel)) {
      (true, _, _) => (strings.saveFailed, colors.error),
      (_, true, _) => (strings.saving, colors.onSurface),
      (_, _, final String draft) => (draft, colors.onSurface),
      _ => (
          strings.saved,
          legibleOn(
            AppPalette.success,
            AppSurfacePalette.of(context).navigationSurface,
          ),
        ),
    };
    return Text(
      label,
      key: const ValueKey('memory_save_status'),
      style: TextStyle(color: ink),
    );
  }
}
