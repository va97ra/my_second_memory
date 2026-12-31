import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// Чем разлинована бухгалтерская книга: строки синим, графы красным.
class LedgerInk {
  const LedgerInk._({
    required this.line,
    required this.column,
    required this.tint,
  });

  factory LedgerInk.of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? _dark : _light;

  static const _light = LedgerInk._(
    line: Color(0x735B8DB8),
    column: Color(0xB3C8504F),
    tint: Color(0x59F2DFAE),
  );
  static const _dark = LedgerInk._(
    line: Color(0x66638FB5),
    column: Color(0xA6B65350),
    tint: Color(0x24406B52),
  );

  /// Строка.
  final Color line;

  /// Графа и черта под шапкой.
  final Color column;

  /// Конторская бумага желтее обычной, а в тёмной книге зеленее.
  final Color tint;
}

/// Лист бухгалтерской книги: конторская бумага с зерном и тенью.
BoxDecoration ledgerDecoration(BuildContext context) => paperDecoration(
      context,
      tint: LedgerInk.of(context).tint,
      radius: paperRadius,
      boxShadow: [
        BoxShadow(
          color: paperShadowColor(context),
          blurRadius: 9,
          offset: const Offset(0, 4),
        ),
      ],
    );

/// Карточка финансов на таком листе.
class LedgerPaper extends StatelessWidget {
  const LedgerPaper({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: ledgerDecoration(context),
        child: child,
      );
}
