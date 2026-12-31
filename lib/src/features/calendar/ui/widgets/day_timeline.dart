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
import 'day_timeline_scale.dart';
import 'day_timeline_shopping_body.dart';

/// Точка входа, если следующий день открыли из продолжения шкалы.
typedef DayTimelineFocus = ({int? draft, String? selected, int minute});

/// Шкала дня: записи и закупки на своих часах. Жесты рамки и табличек живут в
/// их собственных виджетах.
class DayTimeline extends ConsumerStatefulWidget {
  const DayTimeline({
    super.key,
    required this.items,
    required this.onCreate,
    this.shopping = const [],
    this.date,
    this.onNext,
    this.focus,
  });
  final DateTime? date;
  final ValueChanged<DayTimelineFocus>? onNext;
  final DayTimelineFocus? focus;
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
  late int? _draftStart = widget.focus?.draft;
  Key? _draftKey;
  late String? _selectedId = widget.focus?.selected;
  List<DayTimelineBlock> _layout() => layOutDayTimeline(widget.items,
      shopping: widget.shopping, date: widget.date);
  double _startOffset() {
    final blocks = _layout();
    final first = widget.focus?.minute ??
        (blocks.isEmpty || blocks.first.dayOffset > 0
            ? 8 * 60
            : blocks.first.display.start);
    return math.max(0, dayTimelineOffsetOf(first) - dayTimelineHourHeight);
  }

  void _tap(int start, bool tomorrow) {
    PressFeedbackScope.of(context)?.press(PressFeel.card);
    if (tomorrow) {
      widget.onNext?.call((draft: start, selected: null, minute: start));
      return;
    }
    setState(() {
      _selectedId = null;
      _draftStart = start;
      _draftKey = UniqueKey();
    });
  }

  void _select(DayTimelineBlock block) {
    if (block.dayOffset > 0) {
      widget.onNext?.call(
          (draft: null, selected: block.subject.id, minute: block.start));
      return;
    }
    setState(() {
      _selectedId = block.subject.id;
      _draftStart = null;
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final blocks = _layout();
    // Выбранная запись лежит поверх остальных: иначе наехавшая соседка закрыла
    // бы и её саму, и флажки.
    final stacked = [
      for (final block in blocks)
        if (block.subject.id != _selectedId) block,
      for (final block in blocks)
        if (block.subject.id == _selectedId) block,
    ];

    return DayTimelineScale(
      scroll: _scroll,
      date: widget.date,
      onTap: _tap,
      onNext: (minute) =>
          widget.onNext?.call((draft: null, selected: null, minute: minute)),
      children: [
        for (final block in stacked)
          DayTimelineEntry(
            key: ValueKey(block.subject.id),
            block: block,
            selected: block.subject.id == _selectedId,
            onSelect: () => _select(block),
            onOpen: () => context.openPage(_pathOf(block.subject)),
            onSave: (start, end) => _move(block.subject, start, end),
            body: (height) => switch (block.subject) {
              DayTimelineRecord(:final item) =>
                DayTimelineCardBody(item: item, height: height),
              DayTimelineShopping(:final list) =>
                DayTimelineShoppingBody(list: list, height: height),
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
