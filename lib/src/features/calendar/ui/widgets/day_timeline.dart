import 'dart:async';
import 'dart:math' as math;

import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../navigation/page_navigation.dart';
import '../../../memory_items/memory_items.dart';
import '../../../shopping/shopping.dart';
import 'day_timeline_card_body.dart';
import 'day_timeline_draft_frame.dart';
import 'day_timeline_entry.dart';
import 'day_timeline_geometry.dart';
import 'day_timeline_hour_rules.dart';
import 'day_timeline_shopping_body.dart';

/// Шкала дня: записи и закупки на своих часах. Жесты рамки и табличек живут в
/// их собственных виджетах.
class DayTimeline extends ConsumerStatefulWidget {
  const DayTimeline({
    super.key,
    required this.items,
    required this.onCreate,
    this.shopping = const [],
  });
  final List<MemoryItem> items;

  /// Закупки дня: на шкале те, у которых есть время.
  final List<ShoppingList> shopping;
  final void Function(int startMinutes, int endMinutes) onCreate;
  @override
  ConsumerState<DayTimeline> createState() => _DayTimelineState();
}

class _DayTimelineState extends ConsumerState<DayTimeline> {
  late final ScrollController _scroll =
      ScrollController(initialScrollOffset: _startOffset());
  int? _draftStart;
  Key? _draftKey;
  String? _selectedId;
  double _startOffset() {
    final blocks = layOutDayTimeline(widget.items, shopping: widget.shopping);
    final first = blocks.isEmpty ? 8 * 60 : blocks.first.start;
    return math.max(0, dayTimelineOffsetOf(first) - dayTimelineHourHeight);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final blocks = layOutDayTimeline(widget.items, shopping: widget.shopping);
    // Выбранная запись лежит поверх остальных: иначе наехавшая соседка закрыла
    // бы и её саму, и флажки.
    final stacked = [
      for (final block in blocks)
        if (block.subject.id != _selectedId) block,
      for (final block in blocks)
        if (block.subject.id == _selectedId) block,
    ];

    return NotebookPaperFill(
      child: SingleChildScrollView(
        controller: _scroll,
        child: SizedBox(
          height: 24 * dayTimelineHourHeight,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(painter: HourRulesPainter(context)),
              ),
              Positioned.fill(
                  child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTapUp: (details) => setState(() {
                  PressFeedbackScope.of(context)?.press(PressFeel.card);
                  _selectedId = null;
                  _draftStart = dayTimelineMinutesAt(details.localPosition.dy)
                      .clamp(0, 23 * 60);
                  _draftKey = UniqueKey();
                }),
              )),
              for (final block in stacked)
                DayTimelineEntry(
                  key: ValueKey(block.subject.id),
                  block: block,
                  selected: block.subject.id == _selectedId,
                  onSelect: () => setState(() {
                    _selectedId = block.subject.id;
                    _draftStart = null;
                  }),
                  onOpen: () => context.openPage(_pathOf(block.subject)),
                  onSave: (start, end) => _move(block.subject, start, end),
                  body: (shown) => switch (shown.subject) {
                    DayTimelineRecord(:final item) =>
                      DayTimelineCardBody(item: item, height: shown.height),
                    DayTimelineShopping(:final list) =>
                      DayTimelineShoppingBody(list: list, height: shown.height),
                  },
                ),
              if (_draftStart != null)
                DayTimelineDraftFrame(
                  key: _draftKey,
                  start: _draftStart!,
                  onCreate: (start, end) {
                    setState(() => _draftStart = null);
                    widget.onCreate(start, end);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _pathOf(DayTimelineSubject subject) => switch (subject) {
        DayTimelineRecord(:final item) =>
          '/memory/item/${Uri.encodeComponent(item.id)}',
        DayTimelineShopping(:final list) =>
          '/shopping/item/${Uri.encodeComponent(list.id)}',
      };

  /// Табличку протянули: запись и закупка меняют время каждая у себя.
  void _move(DayTimelineSubject subject, int start, int end) {
    switch (subject) {
      case DayTimelineRecord(:final item):
        unawaited(
          saveMemoryEdit(
            ref,
            item.copyWith(
              timeMinutes: start,
              endMinutes: end,
              updatedAt: DateTime.now(),
            ),
            original: item,
          ),
        );
      case DayTimelineShopping(:final list):
        ref.read(shoppingListsControllerProvider.notifier).save(
              list.copyWith(startMinutes: start, endMinutes: end),
            );
    }
  }
}
