import 'dart:math' as math;

import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/memory_card/sticker_paper.dart';
import 'account_card.dart';

/// Сколько карточек аккаунтов в ряду: на телефоне две, на широком экране ряд
/// длиннее, чтобы карточки не вырастали во весь лист.
int accountCardColumns(double width) => math.max(2, width ~/ 240);

/// Ряды карточек аккаунтов внутри прокрутки.
class AccountGrid extends StatelessWidget {
  const AccountGrid({super.key, required this.accountIds});

  final List<String> accountIds;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(
        StickerPaper.gridEdge,
        StickerPaper.headroom,
        StickerPaper.gridEdge,
        4,
      ),
      sliver: SliverWidthBuilder(
        builder: (width) => SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: accountCardColumns(width),
            mainAxisExtent: AccountCard.heightOf(context),
            mainAxisSpacing: StickerPaper.rowGap,
            crossAxisSpacing: StickerPaper.gridGap,
          ),
          itemCount: accountIds.length,
          itemBuilder: (context, index) => AccountCard(
            key: ValueKey(accountIds[index]),
            accountId: accountIds[index],
          ),
        ),
      ),
    );
  }
}
