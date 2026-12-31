import 'package:flutter/material.dart';

/// Ровные ряды одинаковых клавиш: столько в ряд, сколько поместится.
class KeycapGrid extends StatelessWidget {
  const KeycapGrid({
    required this.children,
    this.minWidth = 100,
    this.even = false,
    super.key,
  });

  /// Обычно `KeycapTile`.
  final List<Widget> children;

  /// Уже этого клавиша с подписью не нажимается уверенно.
  final double minWidth;

  /// Ряды без пустых мест: клавиш в каждом поровну, а последний растянут.
  /// Без этого столбцы у соседних сеток стоят ровно друг под другом.
  final bool even;

  static const _gap = 6.0;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return LayoutBuilder(
      builder: (context, box) {
        final room = (box.maxWidth / (minWidth * scale)).floor().clamp(1, 6);
        final rows = (children.length / room).ceil();
        final columns = even ? (children.length / rows).ceil() : room;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: _gap,
          children: [
            for (var row = 0; row < children.length; row += columns)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: _gap,
                  children: [
                    for (var i = row;
                        i < row + columns && (!even || i < children.length);
                        i++)
                      Expanded(
                        child: i < children.length
                            ? children[i]
                            : const SizedBox.shrink(),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
