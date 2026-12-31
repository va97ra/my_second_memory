import 'package:flutter/widgets.dart';

import 'seal_print_image.dart';

/// Оттиск круглой печати на бумаге.
class SealPrint extends StatelessWidget {
  const SealPrint({
    required this.word,
    required this.ink,
    required this.diameter,
    this.lean = 0,
    super.key,
  });

  final String word;
  final Color ink;
  final double diameter;

  /// Насколько печать повёрнута, радианы: ровно её от руки не ставят.
  final double lean;

  @override
  Widget build(BuildContext context) => Transform.rotate(
        angle: lean,
        child: Image(
          image: SealPrintImage(
            word: word.toUpperCase(),
            side: (diameter * MediaQuery.devicePixelRatioOf(context)).ceil(),
          ),
          width: diameter,
          height: diameter,
          color: ink,
          filterQuality: FilterQuality.medium,
          gaplessPlayback: true,
          excludeFromSemantics: true,
        ),
      );
}
