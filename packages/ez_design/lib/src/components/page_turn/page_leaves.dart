import 'package:flutter/widgets.dart';

import '../page_swipe_area.dart';
import 'page_turn_frame.dart';

/// Страница, у которой есть соседние — день, период, месяц: листается пальцем
/// и кнопками.
class PageLeaves extends StatefulWidget {
  const PageLeaves({
    required this.onStep,
    required this.child,
    this.swipeKey,
    super.key,
  });

  /// Сменить содержимое на соседнее: `1` — следующее, `-1` — предыдущее.
  /// `null` — сейчас листать нечего.
  final ValueChanged<int>? onStep;
  final Key? swipeKey;
  final Widget child;

  @override
  State<PageLeaves> createState() => PageLeavesState();
}

class PageLeavesState extends State<PageLeaves> {
  final GlobalKey<PageTurnFrameState> _sheet = GlobalKey();

  /// Листает на соседнюю страницу кнопкой.
  Future<void> turnBy(int step) async {
    final onStep = widget.onStep;
    if (onStep == null || step == 0) return;
    await turnTo(forward: step > 0, switchContent: () => onStep(step));
  }

  /// Листает сразу на далёкую страницу.
  Future<void> turnTo({
    required bool forward,
    required VoidCallback switchContent,
  }) async {
    await _sheet.currentState!.turn(
      direction:
          forward ? PageTurnDirection.forward : PageTurnDirection.backward,
      switchContent: switchContent,
    );
  }

  @override
  Widget build(BuildContext context) => PageSwipeArea(
        key: widget.swipeKey,
        onHorizontalSwipe: widget.onStep,
        sheet: _sheet,
        child: PageTurnFrame(key: _sheet, child: widget.child),
      );
}
