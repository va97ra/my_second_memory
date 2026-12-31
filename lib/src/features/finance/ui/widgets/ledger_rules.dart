import 'package:flutter/material.dart';

import 'ledger_paper.dart';

/// Ширина графы с числом месяца.
const double ledgerDateWidth = 48;

/// Черта под шапкой и под итогом: двойная, как в бухгалтерской книге.
class LedgerDoubleRule extends StatelessWidget {
  const LedgerDoubleRule({super.key});

  @override
  Widget build(BuildContext context) {
    final side = BorderSide(color: LedgerInk.of(context).column);
    return SizedBox(
      height: 4,
      child: DecoratedBox(
        decoration: BoxDecoration(border: Border(top: side, bottom: side)),
      ),
    );
  }
}

/// Строка книги: синяя черта снизу и красные графы сверху донизу. Высоту
/// строке даёт содержимое, поэтому графы соседних строк сходятся сами.
class LedgerRow extends StatelessWidget {
  const LedgerRow({
    required this.child,
    this.date = true,
    this.split = true,
    this.ruled = true,
    super.key,
  });

  final Widget child;

  /// Есть ли слева графа с числом.
  final bool date;

  /// Разделены ли доход и расход.
  final bool split;

  /// Проведена ли черта под строкой.
  final bool ruled;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _LedgerRowPainter(
          ink: LedgerInk.of(context),
          date: date,
          split: split,
          ruled: ruled,
        ),
        child: child,
      );
}

class _LedgerRowPainter extends CustomPainter {
  const _LedgerRowPainter({
    required this.ink,
    required this.date,
    required this.split,
    required this.ruled,
  });

  final LedgerInk ink;
  final bool date;
  final bool split;
  final bool ruled;

  @override
  void paint(Canvas canvas, Size size) {
    if (ruled) {
      canvas.drawRect(
        Rect.fromLTWH(0, size.height - 1, size.width, 1),
        Paint()..color = ink.line,
      );
    }
    final column = Paint()..color = ink.column;
    void draw(double x) =>
        canvas.drawRect(Rect.fromLTWH(x, 0, 1, size.height), column);
    final start = date ? ledgerDateWidth : 0.0;
    if (date) {
      draw(start - 4);
      draw(start - 1);
    }
    if (split) draw(start + (size.width - start) / 2);
  }

  @override
  bool shouldRepaint(_LedgerRowPainter old) =>
      old.ink != ink ||
      old.date != date ||
      old.split != split ||
      old.ruled != ruled;
}
