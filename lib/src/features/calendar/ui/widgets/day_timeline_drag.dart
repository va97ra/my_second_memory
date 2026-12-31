import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/edge_scroll.dart';

/// Жест, которым на шкале тянут что угодно: край рамки или её целиком.
///
/// Запоминает, откуда взяли, и считает смещение за весь жест: за один шаг палец
/// проходит два-три пикселя, по приростам поодиночке точного времени не собрать.
/// У края экрана шкала едет сама, и вещь тянется вместе с ней.
class DayTimelineDrag extends StatefulWidget {
  const DayTimelineDrag({
    super.key,
    required this.minutes,
    required this.onDrag,
    required this.onRelease,
    required this.child,
    this.immediate = true,
    this.onTap,
    this.onLift,
    this.onCancel,
  });

  /// Время, которое берут: начало рамки или её край.
  final int minutes;
  final void Function(int anchor, double travelled) onDrag;
  final VoidCallback onRelease;
  final Widget child;

  /// Тянется ли сразу. Нет — только с удержания, иначе палец не сможет листать
  /// шкалу, начав с записи.
  final bool immediate;
  final VoidCallback? onTap;

  /// Вещь взяли удержанием.
  final VoidCallback? onLift;
  final VoidCallback? onCancel;

  @override
  State<DayTimelineDrag> createState() => _DayTimelineDragState();
}

class _DayTimelineDragState extends State<DayTimelineDrag> {
  /// Едет не быстрее трёх часов в секунду: время ещё успевают остановить.
  final _edges = EdgeScroll(edge: 44, fastest: 3);
  int _anchor = 0;
  bool _dragging = false;

  /// Где палец на экране, где он был на шкале и на экране, когда взял вещь.
  double _finger = 0;
  double _from = 0;
  double _taken = 0;

  /// Шкала под пальцем. У края экрана она едет сама, и время идёт вместе с ней,
  /// даже если палец стоит.
  ScrollPosition? _scale;

  double get _onScale => _finger + (_scale?.pixels ?? 0);

  void _grab(Offset finger) {
    _letGo();
    _dragging = true;
    _anchor = widget.minutes;
    _finger = _taken = finger.dy;
    _scale = Scrollable.maybeOf(context)?.position?..addListener(_report);
    _from = _onScale;
  }

  void _report() => widget.onDrag(_anchor, _onScale - _from);

  void _move(Offset finger) {
    if (!_dragging) return;
    _finger = finger.dy;
    _report();
    _edges.update(context, finger, travelled: _finger - _taken);
  }

  void _letGo() {
    _dragging = false;
    _edges.stop();
    _scale?.removeListener(_report);
    _scale = null;
  }

  void _release() {
    if (!_dragging) return;
    _letGo();
    widget.onRelease();
  }

  // После захвата жеста система может прислать dragEnd при отмене.
  // Откатываем предпросмотр до того, как он станет настоящей правкой.
  void _cancel(PointerCancelEvent _) {
    if (!_dragging) return;
    _letGo();
    if (widget.onCancel case final cancel?) {
      cancel();
    } else {
      widget.onDrag(_anchor, 0);
    }
  }

  @override
  void dispose() {
    _letGo();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onLongPressStart: (details) {
        _grab(details.globalPosition);
        widget.onLift?.call();
      },
      onLongPressMoveUpdate: (details) => _move(details.globalPosition),
      onLongPressEnd: (_) => _release(),
      // Мышью берём запись сразу. Пальцем её можно пролистнуть без переноса.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        supportedDevices:
            widget.immediate ? null : const {PointerDeviceKind.mouse},
        dragStartBehavior: DragStartBehavior.down,
        onVerticalDragStart: (details) {
          _grab(details.globalPosition);
          if (!widget.immediate) widget.onLift?.call();
        },
        onVerticalDragUpdate: (details) => _move(details.globalPosition),
        onVerticalDragEnd: (_) => _release(),
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerCancel: _cancel,
          child: widget.child,
        ),
      ),
    );
  }
}
