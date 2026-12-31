import 'package:flutter/material.dart';

import 'finger_press.dart';
import 'press_feedback.dart';

/// Слой кнопки Material, который слышит палец сам и сразу: сама она в прокрутке
/// узнаёт о нажатии на 100 мс позже. Звук и толчок у всех её кнопок отсюда.
ButtonLayerBuilder heardPress(ButtonLayerBuilder? background) =>
    (context, states, child) => MaterialPress(
          states: states,
          builder: (context, states) =>
              background?.call(context, states, child) ??
              child ??
              const SizedBox.shrink(),
        );

class MaterialPress extends StatefulWidget {
  const MaterialPress({required this.states, required this.builder, super.key});

  /// Что о себе знает сама кнопка. Нажатие с клавиатуры видно только здесь.
  final Set<WidgetState> states;
  final Widget Function(BuildContext context, Set<WidgetState> states) builder;

  /// Нажата ли сейчас кнопка, внутри которой лежит [context].
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Pressed>()?.value ?? false;

  @override
  State<MaterialPress> createState() => _MaterialPressState();
}

class _MaterialPressState extends State<MaterialPress> {
  bool _finger = false;
  late bool _pressed = _now;

  bool get _now => _finger || widget.states.contains(WidgetState.pressed);

  @override
  void didUpdateWidget(MaterialPress oldWidget) {
    super.didUpdateWidget(oldWidget);
    _answer();
  }

  void _touch(bool finger) {
    setState(() => _finger = finger);
    _answer();
  }

  void _answer() {
    if (_pressed == _now) return;
    _pressed = _now;
    final feedback = PressFeedbackScope.of(context);
    _pressed
        ? feedback?.press(PressFeel.key)
        : feedback?.release(PressFeel.key);
  }

  @override
  Widget build(BuildContext context) => FingerPress(
        enabled: !widget.states.contains(WidgetState.disabled),
        instant: true,
        onPress: () => _touch(true),
        onRelease: () => _touch(false),
        onCancel: () => _touch(false),
        child: _Pressed(
          value: _pressed,
          child: Builder(
            builder: (context) => widget.builder(
              context,
              {...widget.states, if (_pressed) WidgetState.pressed},
            ),
          ),
        ),
      );
}

class _Pressed extends InheritedWidget {
  const _Pressed({required this.value, required super.child});

  final bool value;

  @override
  bool updateShouldNotify(_Pressed oldWidget) => value != oldWidget.value;
}
