import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../navigation/page_turn_navigation.dart';
import '../../../shared/ui/memory_card/even_wrap.dart';
import '../../../shared/ui/memory_card/sticker_paper.dart';
import '../../../shared/ui/screen_chrome.dart';
import '../../accounts/accounts.dart' show accountCardColumns;
import '../state/shopping_selectors.dart';
import 'widgets/shopping_card.dart';
import 'widgets/shopping_section_label.dart';

/// Вкладка «Покупки»: закупки карточками по две в ряд, как аккаунты.
///
/// Единственное место, где закупка создаётся. Календарь только показывает
/// её на её дне.
class ShoppingScreen extends ConsumerWidget {
  const ShoppingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final tab = ref.watch(shoppingTabProvider);
    final height = ShoppingCard.heightOf(context);

    Widget grid(List<String> ids) => EvenWrap(
          columns: accountCardColumns,
          itemHeight: height,
          children: [
            for (final id in ids) ShoppingCard(key: ValueKey(id), listId: id),
          ],
        );

    return Scaffold(
      body: WarmGradientBackground(
        child: CustomScrollView(
          slivers: [
            MainSliverAppBar(
              title: strings.shopping,
              backLocation: '/calendar',
              hint: strings.shoppingPageHint,
              trailing: IconButton(
                key: const ValueKey('shopping_add'),
                tooltip: strings.addShopping,
                onPressed: () => _create(context),
                icon: const Icon(Icons.add_rounded, size: 22),
                style: notebookIconButtonStyle(),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                StickerPaper.gridEdge,
                4,
                StickerPaper.gridEdge,
                24,
              ),
              sliver: SliverList.list(
                children: [
                  if (tab.ahead.isEmpty && tab.confirmed.isEmpty)
                    AppEmptyState(
                      icon: Icons.shopping_cart_rounded,
                      title: strings.shoppingEmpty,
                      actionLabel: strings.addShopping,
                      onAction: () => _create(context),
                    ),
                  if (tab.ahead.isNotEmpty) ...[
                    ShoppingSectionLabel(strings.shoppingAhead),
                    grid(tab.ahead),
                  ],
                  if (tab.confirmed.isNotEmpty) ...[
                    ShoppingSectionLabel(strings.shoppingConfirmedSection),
                    grid(tab.confirmed),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _create(BuildContext context) => context.pageTurnPush('/shopping/new');
}
