import 'dart:math' as math;

import 'package:flutter/gestures.dart';

/// Как палец лёг на экран: сильно или слегка, быстро или не торопясь.
///
/// Силу прямо меряет мало какой экран, зато у сильного нажатия больше
/// отпечаток. То и другое у каждого пальца и телефона своё, поэтому нажатие
/// сравнивается с обычным нажатием этого человека, а не с готовым числом.
class FingerTouch {
  FingerTouch({Duration Function()? clock}) : _clock = clock ?? _uptime();

  static Duration Function() _uptime() {
    final watch = Stopwatch()..start();
    return () => watch.elapsed;
  }

  /// Быстрее этого палец только тронул клавишу, дольше нижнего держал её.
  static const _quick = Duration(milliseconds: 70);
  static const _slow = Duration(milliseconds: 260);

  final Duration Function() _clock;
  final _landing = _Habit();
  final _peak = _Habit();

  int? _pointer;
  Duration _downAt = Duration.zero;
  _Print _print = const _Print(0, 0);

  /// С какой силой палец ударил по стеклу: 0 — едва, 0.5 — как обычно, 1 —
  /// со всей силы. Известно сразу, в миг нажатия.
  double get strike => _strike;
  double _strike = 0.5;

  /// С какой силой вещь держали: отпечаток за касание успевает вырасти.
  double get weight => _peak.compare(_print);

  /// Насколько резким было касание: 1 — отдёрнул палец, 0 — подержал.
  double get quickness {
    final held = (_clock() - _downAt - _quick).inMicroseconds;
    return 1 - (held / (_slow - _quick).inMicroseconds).clamp(0.0, 1.0);
  }

  /// Получает все касания экрана подряд.
  void observe(PointerEvent event) {
    switch (event) {
      case PointerDownEvent():
        _pointer = event.pointer;
        _downAt = _clock();
        _print = _Print.of(event);
        _strike = _landing.compare(_print);
        _landing.learn(_print);
      case PointerMoveEvent() when event.pointer == _pointer:
        _print = _print.widest(_Print.of(event));
      case PointerUpEvent() when event.pointer == _pointer:
        _peak.learn(_print);
      default:
    }
  }
}

/// Отпечаток пальца: его размер на стекле и сила, если экран её меряет.
class _Print {
  const _Print(this.radius, this.pressure);

  /// У мыши отпечатка нет, и все её нажатия одинаковы.
  _Print.of(PointerEvent event)
      : this(
          event.radiusMajor,
          event.kind == PointerDeviceKind.mouse ? 0 : event.pressure,
        );

  final double radius;
  final double pressure;

  _Print widest(_Print other) => _Print(
        math.max(radius, other.radius),
        math.max(pressure, other.pressure),
      );
}

/// Обычное нажатие человека, по последним двум десяткам касаний.
class _Habit {
  final _radius = _Usual(leastSpread: 1.2);
  final _pressure = _Usual(leastSpread: 0.03);

  double compare(_Print print) => (0.5 +
          0.2 * _radius.deviation(print.radius) +
          0.2 * _pressure.deviation(print.pressure))
      .clamp(0.0, 1.0);

  void learn(_Print print) {
    _radius.learn(print.radius);
    _pressure.learn(print.pressure);
  }
}

/// Среднее и обычный разброс одной величины.
class _Usual {
  _Usual({required this.leastSpread});

  static const _memory = 20;

  /// Меньшую разницу экран даёт и сам, пока палец лежит неподвижно.
  final double leastSpread;

  int _count = 0;
  double _mean = 0;
  double _spread = 0;

  /// На сколько обычных разбросов [value] больше среднего.
  double deviation(double value) => _count == 0
      ? 0
      : ((value - _mean) / math.max(_spread, leastSpread)).clamp(-2.5, 2.5);

  void learn(double value) {
    _count = math.min(_count + 1, _memory);
    final step = value - _mean;
    _mean += step / _count;
    if (_count > 1) _spread += (step.abs() - _spread) / _count;
  }
}
