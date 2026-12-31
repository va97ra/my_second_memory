import 'package:ez_design/ez_design.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'channel_press_feedback.dart';
import 'press_feel_settings.dart';

/// Отклик, настроенный так, как выбрал человек.
final pressFeedbackProvider = Provider<ChannelPressFeedback>((ref) {
  final feedback = ChannelPressFeedback();
  void apply() => feedback.configure(
        sounds: ref.read(pressSoundOnProvider)
            ? ref.read(pressSoundsProvider)
            : const {},
        haptics: ref.read(pressHapticsProvider),
      );
  ref
    ..listen(pressSoundsProvider, (previous, next) => apply())
    ..listen(pressSoundOnProvider, (previous, next) => apply())
    ..listen(pressHapticsProvider, (previous, next) => apply());
  apply();
  // Каждое касание экрана, чьим бы оно ни было: звук сравнивает его с обычным.
  final touches = GestureBinding.instance.pointerRouter
    ..addGlobalRoute(feedback.touch.observe);
  ref.onDispose(() => touches.removeGlobalRoute(feedback.touch.observe));
  return feedback;
});

/// Раздаёт отклик всем кнопкам приложения.
class PressFeelHost extends ConsumerWidget {
  const PressFeelHost({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => PressFeedbackScope(
        feedback: ref.watch(pressFeedbackProvider),
        child: child,
      );
}
