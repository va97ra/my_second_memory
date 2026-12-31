import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'finger_press.dart';
import 'page_motion/press_origin.dart';
import 'press_feedback.dart';
import 'press_pulse.dart';

/// Нажатие без волны: клавиша мягко сжимается и на миг притеняется.
///
/// Материаловская волна здесь не годится. Она рисуется на ближайшем материале
/// выше по дереву — а это материал `Scaffold` во весь экран, — и закрывает
/// задник заливкой.
class NotebookPressable extends StatefulWidget {
  const NotebookPressable({
    required this.child,
    required this.onTap,
    this.borderRadius = const BorderRadius.all(Radius.circular(8)),
    this.pulse = true,
    this.feel = PressFeel.soft,
    this.keyboard = false,
    this.onHighlightChanged,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;

  /// Сжиматься ли самому. Выключают, когда сжимается вещь снаружи: плитка дня,
  /// листок целиком.
  final bool pulse;

  /// Чем отвечает нажатие: толчок и звук. `null` — молчит.
  final PressFeel? feel;

  /// Только для самостоятельной кнопки. Составные карточки с текстовыми
  /// полями и другими кнопками управляют фокусом самостоятельно.
  final bool keyboard;
  final ValueChanged<bool>? onHighlightChanged;

  @override
  State<NotebookPressable> createState() => _NotebookPressableState();
}

class _NotebookPressableState extends State<NotebookPressable> {
  bool _pressed = false;
  bool _focused = false;

  void _setPressed(bool value) {
    setState(() => _pressed = value);
    widget.onHighlightChanged?.call(value);
    final feel = widget.feel;
    if (feel == null || !feel.travels) return;
    final feedback = PressFeedbackScope.of(context);
    value ? feedback?.press(feel) : feedback?.release(feel);
  }

  void _activate() {
    final feel = widget.feel;
    if (feel != null && !feel.travels) {
      PressFeedbackScope.of(context)?.press(feel);
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final pressedTint = Colors.black.withValues(alpha: 0.08);
    final button = Semantics(
      button: true,
      enabled: enabled,
      child: PressOrigin(
        child: _touched(
          enabled,
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: enabled ? _activate : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 70),
              foregroundDecoration: BoxDecoration(
                borderRadius: widget.borderRadius,
                color: _pressed ? pressedTint : Colors.transparent,
                border: _focused
                    ? Border.all(
                        color: Theme.of(context).colorScheme.primary, width: 2)
                    : null,
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
    if (!widget.keyboard || !enabled) return button;
    return FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      onShowFocusHighlight: (value) => setState(() => _focused = value),
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
          _activate();
          return null;
        }),
      },
      child: button,
    );
  }

  Widget _touched(bool enabled, Widget child) {
    final travels = widget.feel?.travels ?? false;
    return widget.pulse
        ? PressPulse(
            enabled: enabled,
            instant: travels,
            onPress: () => _setPressed(true),
            onRelease: () => _setPressed(false),
            onCancel: () => _setPressed(false),
            child: child,
          )
        : FingerPress(
            enabled: enabled,
            instant: travels,
            // Вещь с ходом нажимается сама, а у остальных сжимается то, на чём
            // они лежат.
            claims: travels,
            onPress: () => _setPressed(true),
            onRelease: () => _setPressed(false),
            onCancel: () => _setPressed(false),
            child: child,
          );
  }
}
