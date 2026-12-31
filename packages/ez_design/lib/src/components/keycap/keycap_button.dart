import 'package:flutter/material.dart';

import '../notebook_pressable.dart';
import '../press_feedback.dart';
import 'keycap.dart';

/// Клавиша, которую жмут: крышка уходит в гнездо под пальцем, со звуком и
/// толчком. Кнопки Material получают тот же вид через тему, а это клавиша для
/// всего остального: калькулятора и панелей.
class KeycapButton extends StatefulWidget {
  const KeycapButton({
    required this.face,
    required this.onTap,
    required this.child,
    this.held = false,
    this.keyboard = false,
    this.radius = Keycap.usualRadius,
    this.feel = PressFeel.key,
    super.key,
  });

  final Color face;

  /// `null` — нажимать нечего: клавиша погашена и лежит в гнезде.
  final VoidCallback? onTap;

  /// Клавиша осталась нажатой, как на старом магнитофоне: так видно, что
  /// включено сейчас.
  final bool held;

  /// Можно ли дойти до неё с клавиатуры компьютера.
  final bool keyboard;
  final double radius;

  /// Чем отвечает клавиша: у прибора, панели и денег звук свой.
  final PressFeel feel;
  final Widget child;

  @override
  State<KeycapButton> createState() => _KeycapButtonState();
}

class _KeycapButtonState extends State<KeycapButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) => NotebookPressable(
        onTap: widget.onTap,
        onHighlightChanged: (value) => setState(() => _pressed = value),
        feel: widget.feel,
        keyboard: widget.keyboard,
        // Утапливается сама крышка, и сжимать её вдобавок незачем.
        pulse: false,
        child: Keycap(
          face: widget.face,
          pressed: _pressed || widget.held,
          enabled: widget.onTap != null,
          radius: widget.radius,
          child: widget.child,
        ),
      );
}
