import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import 'finger_press.dart';

/// Отклик на палец: вещь мягко сжимается, а отпущенная пружинит обратно, чуть
/// проскочив своё место. Один на всё приложение.
///
/// Короткое нажатие проигрывается целиком: иначе от быстрого тапа отклика бы не
/// осталось. Сжатие зависит от размера: маленькая кнопка уходит заметно, а широкая
/// на те же несколько пикселей, а не на треть экрана.
class PressPulse extends StatefulWidget {
  const PressPulse({
    required this.child,
    this.pressed,
    this.onPress,
    this.onRelease,
    this.onCancel,
    this.enabled = true,
    this.claims = true,
    this.instant = false,
    super.key,
  });

  /// Сколько длится короткое нажатие: сжатие и возврат.
  static const duration = Duration(milliseconds: 140);

  /// Нажатие, о котором сообщают снаружи: так кнопки Material знают его сами.
  /// Null — виджет слушает палец сам.
  final bool? pressed;

  /// Вещь нажали, отпустили или стали листать, см. [FingerPress].
  final VoidCallback? onPress;
  final VoidCallback? onRelease;
  final VoidCallback? onCancel;

  /// Погашенная вещь на палец не отвечает.
  final bool enabled;
  final bool claims;
  final bool instant;
  final Widget child;

  @override
  State<PressPulse> createState() => _PressPulseState();
}

class _PressPulseState extends State<PressPulse>
    with SingleTickerProviderStateMixin {
  static const _maxDepth = 0.06;
  static const _pixels = 10.0;

  /// Пружина возврата: проскакивает место один раз и сразу успокаивается.
  static final _spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 900,
    ratio: 0.52,
  );

  /// Сжатие: 0 — на месте, 1 — вдавлена. Ниже нуля пружина проскакивает.
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: PressPulse.duration * 0.5,
    lowerBound: -0.5,
    value: 0,
  );

  double _depth = _maxDepth;
  bool _held = false;

  @override
  void didUpdateWidget(PressPulse oldWidget) {
    super.didUpdateWidget(oldWidget);
    final pressed = widget.pressed;
    if (pressed == null || pressed == oldWidget.pressed) return;
    if (!pressed) {
      unawaited(_released());
      return;
    }
    // Размер можно измерить после раскладки этого кадра.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.pressed == true) _pressDown();
    });
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  void _pressDown() {
    final side = context.size?.longestSide ?? 0;
    _depth = side <= 0 ? _maxDepth : math.min(_maxDepth, _pixels / side);
    _held = true;
    _squeeze();
    widget.onPress?.call();
  }

  TickerFuture _squeeze() => _press.animateTo(1, curve: Curves.easeOutCubic);

  TickerFuture _springBack() => _press.animateWith(
        SpringSimulation(_spring, _press.value, 0, 0, snapToEnd: true),
      );

  Future<void> _released() async {
    _held = false;
    widget.onRelease?.call();
    try {
      await _squeeze().orCancel;
      if (mounted && !_held) await _springBack().orCancel;
    } on TickerCanceled {
      // Виджет ушёл с экрана посреди нажатия: доигрывать некому.
    }
  }

  void _cancelled() {
    _held = false;
    _springBack();
    widget.onCancel?.call();
  }

  @override
  Widget build(BuildContext context) {
    final squeezed = AnimatedBuilder(
      animation: _press,
      child: widget.child,
      builder: (context, child) => Transform.scale(
        key: const ValueKey('press_pulse'),
        scale: 1 - _press.value * _depth,
        child: child,
      ),
    );
    if (widget.pressed != null) return squeezed;
    return FingerPress(
      enabled: widget.enabled,
      claims: widget.claims,
      instant: widget.instant,
      onPress: _pressDown,
      onRelease: _released,
      onCancel: _cancelled,
      child: squeezed,
    );
  }
}
