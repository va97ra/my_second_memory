import 'package:ez_core/ez_core.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/memory_card/ruled_miniature.dart';
import 'day_timeline_paper.dart';
import 'day_timeline_drag.dart';
import 'day_timeline_frame.dart';
import 'day_timeline_geometry.dart';

/// Новый лист: его растягивают на нужное время, а нажатие открывает редактор.
/// Живёт, пока его не открыли или не заменили другим.
class DayTimelineDraftFrame extends StatefulWidget {
  const DayTimelineDraftFrame({
    super.key,
    required this.start,
    required this.onCreate,
  });

  final int start;
  final void Function(int start, int end) onCreate;

  @override
  State<DayTimelineDraftFrame> createState() => _DayTimelineDraftFrameState();
}

class _DayTimelineDraftFrameState extends State<DayTimelineDraftFrame> {
  late int _start = widget.start;
  late int _end = widget.start + 60;

  @override
  void initState() {
    super.initState();
    // Лист у края экрана выезжает целиком: иначе не взяться за флажок.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.findRenderObject()?.showOnScreen(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 170),
            curve: Curves.easeOutCubic,
          );
    });
  }

  void _carry(int anchor, double travelled) {
    final length = _end - _start;
    final moved = dayTimelineCarriedStart(anchor, travelled);
    setState(() {
      _start = moved;
      _end = moved + length;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return DayTimelineFrame(
      start: _start,
      end: _end,
      showFlags: true,
      showRange: true,
      onDragStartEdge: (anchor, travelled) => setState(
        () => _start = dayTimelineDraggedStart(anchor, travelled, end: _end),
      ),
      onDragEndEdge: (anchor, travelled) => setState(
        () => _end = dayTimelineDraggedEnd(anchor, travelled, start: _start),
      ),
      onRelease: () {},
      child: DayTimelineDrag(
        minutes: _start,
        onDrag: _carry,
        onRelease: () {},
        onTap: () => widget.onCreate(_start, _end),
        child: DayTimelinePaper(
          start: _start,
          end: _end,
          accent: colors.primary,
          selected: true,
          body: (height) => Padding(
            padding: const EdgeInsets.fromLTRB(7, 4, 7, 3),
            child: RuledMiniature(
              text: (page) => TextSpan(
                text: AppStrings.of(context).tapToWrite,
                style: page,
              ),
              ink: colors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
