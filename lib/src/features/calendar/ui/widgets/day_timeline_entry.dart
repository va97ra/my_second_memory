import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/memory_card/memory_item_presentation.dart';
import 'day_timeline_paper.dart';
import 'day_timeline_drag.dart';
import 'day_timeline_frame.dart';
import 'day_timeline_geometry.dart';
import 'day_timeline_shopping_body.dart';

/// Табличка на шкале — запись или закупка. Пока её тянут, двигается только
/// картинка: в хранилище она попадает один раз, когда палец отпустили, а не
/// на каждую минуту по дороге.
class DayTimelineEntry extends StatefulWidget {
  const DayTimelineEntry({
    super.key,
    required this.block,
    required this.selected,
    required this.onSelect,
    required this.onOpen,
    required this.onSave,
    required this.body,
  });

  final DayTimelineBlock block;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onOpen;

  /// Новое время таблички: начало и конец в минутах от полуночи.
  final void Function(int start, int end) onSave;

  /// Содержимое таблички на её текущей высоте.
  final Widget Function(double height) body;

  @override
  State<DayTimelineEntry> createState() => _DayTimelineEntryState();
}

class _DayTimelineEntryState extends State<DayTimelineEntry> {
  DayTimelineBlock? _preview;

  DayTimelineBlock get _shown => _preview ?? widget.block;

  void _show(int start, int end) => setState(
        () => _preview = widget.block.movedTo(start, end),
      );

  void _carry(int anchor, double travelled) {
    final length = _shown.end - _shown.start;
    final moved = dayTimelineCarriedStart(anchor, travelled);
    _show(moved, moved + length);
  }

  void _cancel() {
    if (_preview != null) setState(() => _preview = null);
  }

  void _commit() {
    final shown = _preview;
    final block = widget.block;
    if (shown != null &&
        (shown.start != block.start || shown.end != block.end)) {
      widget.onSave(shown.start, shown.end);
    }
    setState(() => _preview = null);
  }

  Color _accent(BuildContext context) => switch (widget.block.subject) {
        DayTimelineRecord(:final item) =>
          memoryAccentColor(AppThemeColors.of(context), item),
        DayTimelineShopping(:final list) =>
          DayTimelineShoppingBody.accentOf(context, list),
      };

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    final paper = DayTimelinePaper(
      start: shown.start,
      end: shown.end,
      dayOffset: shown.dayOffset,
      accent: _accent(context),
      selected: widget.selected,
      done: shown.subject.isDone,
      body: widget.body,
    );
    final onTap = widget.selected ? widget.onOpen : widget.onSelect;
    return DayTimelineFrame(
      start: shown.start,
      end: shown.end,
      dayOffset: shown.dayOffset,
      indent: widget.block.indent,
      showFlags: widget.selected,
      showRange: _preview != null,
      onDragStartEdge: (anchor, travelled) => _show(
        dayTimelineDraggedStart(anchor, travelled, end: shown.end),
        shown.end,
      ),
      onDragEndEdge: (anchor, travelled) {
        final end =
            dayTimelineDraggedEnd(anchor, travelled, start: shown.start);
        _show(
            shown.start,
            shown.dayOffset < 0 && end < CalendarInterval.day
                ? CalendarInterval.day
                : end);
      },
      onRelease: _commit,
      onCancel: _cancel,
      child: shown.dayOffset != 0
          ? GestureDetector(
              behavior: HitTestBehavior.opaque, onTap: onTap, child: paper)
          : DayTimelineDrag(
              minutes: shown.start,
              // Выбранную запись тянут сразу, остальные — с удержания: иначе с них
              // нельзя было бы начать листать шкалу.
              immediate: widget.selected,
              onDrag: _carry,
              onRelease: _commit,
              // Первое нажатие поднимает запись наверх и даёт флажки, второе открывает.
              onTap: onTap,
              onLift: widget.onSelect,
              onCancel: _cancel,
              child: paper,
            ),
    );
  }
}
