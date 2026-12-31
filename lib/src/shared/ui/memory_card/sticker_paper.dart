import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

import 'done_paper.dart';

/// Листок, приколотый к стене булавкой, с цветной полосой сверху. Рамки у него
/// нет — от стены его отделяют край и тень.
class StickerPaper extends StatelessWidget {
  const StickerPaper({
    super.key,
    required this.id,
    required this.accent,
    required this.strip,
    required this.child,
    this.lifted = false,
    this.tint,
    this.festive = false,
    this.done = false,
  });

  /// Высота цветной полосы с подписями.
  static const stripHeight = 20.0;

  /// Промежуток между карточками и отступ ряда от края: один на все сетки.
  static const gridGap = 8.0;
  static const gridEdge = 12.0;

  /// Между рядами и над первым: здесь торчит булавка нижнего ряда.
  static const rowGap = 14.0;
  static const headroom = 10.0;

  /// Куда воткнута булавка, считая от середины верхнего края.
  static const _pin = Offset(0, 5);

  /// Чей это листок: снятый со стены, он должен вернуться на своё место.
  final Object id;
  final Color accent;
  final Widget strip;
  final Widget child;

  /// Карточку несут: тень от неё больше.
  final bool lifted;

  /// Чем подкрашен сам лист.
  final Color? tint;

  /// Праздничный: по краям мишура и серпантин, на бумаге конфетти.
  final bool festive;

  /// Дело сделано: бумага сереет, украшения сняты.
  final bool done;

  @override
  Widget build(BuildContext context) {
    final look = '$id'.codeUnits.fold(0, (sum, unit) => sum * 31 + unit) % 997;
    return Stack(
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        WallSheet(
          id: id,
          pin: _pin,
          child: DecoratedBox(
            decoration: BoxDecoration(boxShadow: lifted ? _aloft : null),
            child: PinnedSheet(
              look: look,
              paper: _paper(context),
              strip: accent,
              stripHeight: stripHeight,
              trim: festive && !done ? AppTextures.partyTrim : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: stripHeight, child: strip),
                  Expanded(child: done ? DoneInk(child: child) : child),
                ],
              ),
            ),
          ),
        ),
        // Листок, который несут, уже снят со стены.
        if (!lifted)
          Positioned(
            top: _pin.dy - WallPin.size / 2,
            left: 0,
            right: 0,
            child: Center(
              child: WallPin(sheet: accent, lean: (look % 5 - 2) * 0.07),
            ),
          ),
      ],
    );
  }

  /// Подкрашенная бумага не спорит с тем, что на ней написано: самые бледные
  /// чернила читаются на ней и там, где на сгиб падает свет.
  Color _paper(BuildContext context) {
    if (done) return donePaperOf(context);
    final paper = paperColorOf(context);
    final tint = this.tint;
    if (tint == null) return paper;
    return legibleOn(
      Color.alphaBlend(tint, paper),
      Theme.of(context).colorScheme.onSurfaceVariant,
      ratio: 5.4,
    );
  }

  /// Листок, который несут, далеко от стены.
  static const _aloft = [
    BoxShadow(
      color: Color(0x66000000),
      offset: Offset(6, 18),
      blurRadius: 22,
    ),
  ];
}
