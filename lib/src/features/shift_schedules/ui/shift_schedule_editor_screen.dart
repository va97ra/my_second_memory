import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../navigation/page_navigation.dart';
import '../../../shared/ui/memory_card/sticker_paper.dart';
import '../../../shared/ui/record_loading_view.dart';
import '../../../shared/ui/screen_chrome.dart';
import '../state/shift_editor_draft.dart';
import '../state/shift_schedules_controller.dart';
import 'widgets/shift_editor_cards.dart';

/// Окно создания и правки графика. Сверху полоса с названием, ниже каждая
/// настройка на своей карточке: нажатие открывает её.
///
/// Получает идентификатор и читает график сам.
class ShiftScheduleEditorScreen extends ConsumerStatefulWidget {
  const ShiftScheduleEditorScreen({super.key, this.scheduleId});

  final String? scheduleId;

  @override
  ConsumerState<ShiftScheduleEditorScreen> createState() =>
      _ShiftScheduleEditorScreenState();
}

class _ShiftScheduleEditorScreenState
    extends ConsumerState<ShiftScheduleEditorScreen> {
  ShiftSchedule? _schedule;
  bool _saving = false;
  bool _failed = false;
  ShiftEditorDraft? _draft;

  @override
  void dispose() {
    _draft?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final id = widget.scheduleId;
    final loadState = id == null ? null : ref.watch(shiftSchedulesLoadProvider);
    final stored = id == null ? null : ref.watch(shiftScheduleByIdProvider(id));
    if (_draft == null) {
      final loading = recordLoadingView(
        context,
        load: loadState,
        found: stored != null,
      );
      if (loading != null) return loading;
      _schedule = stored;
      _draft = ShiftEditorDraft(stored);
    }
    final draft = _draft!;

    return Scaffold(
      body: WarmGradientBackground(
        child: Column(
          children: [
            MainPageHeader(
              title: _schedule == null
                  ? strings.addShiftSchedule
                  : strings.editShiftSchedule,
              backLocation: '/settings/shifts',
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  StickerPaper.gridEdge,
                  4,
                  StickerPaper.gridEdge,
                  12,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: ListenableBuilder(
                      listenable: draft.updates,
                      builder: (context, _) => ShiftEditorCards(
                        draft: draft,
                        scheduleId: widget.scheduleId,
                      ),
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
    final draft = _draft;
    if (_saving || draft == null) return;
    final schedule = draft.toSchedule(_schedule?.id);
    if (schedule == null) return;

    final controller = ref.read(shiftSchedulesControllerProvider.notifier);
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      if (_schedule == null) {
        await controller.add(schedule);
      } else {
        await controller.update(schedule);
      }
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
}
