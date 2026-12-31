import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Прокручивает список, пока вещь тянут у его верхнего или нижнего края: иначе
/// до дня или часа, которого не видно на экране, не дотянуть.
class EdgeScroll {
  EdgeScroll({this.edge = 72, this.fastest = 14});

  /// Полоса у края, в которой список едет.
  final double edge;

  /// На сколько он сдвигается за шаг у самого края. Дальше от края медленнее.
  final double fastest;

  static const _tick = Duration(milliseconds: 16);

  Timer? _timer;
  double _step = 0;
  ScrollPosition? _position;

  /// [travelled] — насколько палец ушёл от места, где взял вещь. Нужен, когда
  /// вещь могла лежать у самого края: список едет, только если её ведут к
  /// краю, и тем быстрее, чем дальше увели.
  void update(BuildContext context, Offset pointer, {double? travelled}) {
    final scrollable = Scrollable.maybeOf(context);
    final box = scrollable?.context.findRenderObject();
    if (scrollable == null || box is! RenderBox) return;
    final top = box.localToGlobal(Offset.zero).dy;
    final bottom = top + box.size.height;
    _position = scrollable.position;
    var pull = pointer.dy < top + edge
        ? (pointer.dy - top - edge) / edge
        : math.max(0.0, (pointer.dy - bottom + edge) / edge);
    if (travelled != null) {
      final led = travelled / edge;
      pull = pull < 0
          ? math.max(pull, math.min(led, 0))
          : math.min(pull, math.max(led, 0));
    }
    _step = fastest * pull.clamp(-1.0, 1.0);
    if (_step == 0) {
      stop();
    } else {
      _timer ??= Timer.periodic(_tick, (_) => _scroll());
    }
  }

  void _scroll() {
    final position = _position;
    if (position == null || !position.hasPixels) return stop();
    position.jumpTo(
      (position.pixels + _step).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      ),
    );
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }
}
