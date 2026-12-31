import 'package:flutter/material.dart';

import 'device_key.dart';

/// Насколько клавиша может быть выше своей ширины.
///
/// Без потолка `Expanded` растягивал ряды на всю доступную высоту, и на
/// планшете в портрете клавиши превращались в вертикальные плашки. Лишнюю
/// высоту лучше отдать полям, чем строке цифр.
const double _maxKeyAspect = 1.25;

/// Клавиатура прибора: ряды равных клавиш на всё отведённое место.
class DeviceKeyGrid extends StatelessWidget {
  const DeviceKeyGrid({required this.columns, required this.keys, super.key})
      : assert(keys.length % columns == 0);

  final int columns;

  /// Клавиши по строкам.
  final List<Widget> keys;

  @override
  Widget build(BuildContext context) {
    final rows = keys.length ~/ columns;
    return LayoutBuilder(
      builder: (context, box) {
        final width = (box.maxWidth - deviceKeyGap * (columns - 1)) / columns;
        final most = width * _maxKeyAspect * rows + deviceKeyGap * (rows - 1);
        return Center(
          child: SizedBox(
            height: box.maxHeight < most ? box.maxHeight : most,
            child: Column(
              spacing: deviceKeyGap,
              children: [
                for (var row = 0; row < rows; row++)
                  Expanded(
                    child: Row(
                      spacing: deviceKeyGap,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final key
                            in keys.skip(row * columns).take(columns))
                          Expanded(child: key),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
