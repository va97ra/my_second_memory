import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../navigation/page_navigation.dart';
import '../../../../shared/ui/memory_card/sticker_paper.dart';
import '../../../../shared/ui/memory_card/sticker_strip.dart';
import '../../state/accounts_controller.dart';
import 'account_card_header.dart';
import 'account_contents.dart';
import 'account_tint.dart';
import 'account_tint_strip.dart';

/// Карточка аккаунта на той же бумаге, что и записки: чей это аккаунт и что в
/// нём сохранено. Значений на ней нет: общий экран видит и тот, кто стоит
/// рядом. Нажатие открывает аккаунт, нажатие на букву — выбор цвета.
///
/// Получает идентификатор и читает аккаунт сама, из общего хранилища.
class AccountCard extends ConsumerStatefulWidget {
  const AccountCard({super.key, required this.accountId});

  static const _bodyInset = 8.0;

  /// Все карточки одной высоты: под название с адресом и ряд значков.
  static double heightOf(BuildContext context) =>
      StickerPaper.stripHeight +
      _bodyInset * 2 +
      MediaQuery.textScalerOf(context).scale(44) +
      32;

  final String accountId;

  @override
  ConsumerState<AccountCard> createState() => _AccountCardState();
}

class _AccountCardState extends ConsumerState<AccountCard> {
  bool _picking = false;
  int? _pickedHue;

  void _togglePicker(AccountItem account) {
    setState(() {
      _picking = !_picking;
      _pickedHue = account.tintHue;
    });
  }

  Future<void> _savePicked(AccountItem account) async {
    final hue = _pickedHue;
    setState(() => _picking = false);
    if (hue == account.tintHue) return;
    await ref.read(accountsControllerProvider.notifier).update(
          hue == null
              ? account.copyWith(clearTintHue: true)
              : account.copyWith(tintHue: hue),
        );
  }

  Future<void> _open(AccountItem account) => context
      .openPage('/tools/accounts/item/${Uri.encodeComponent(account.id)}');

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(accountByIdProvider(widget.accountId));
    if (account == null) return const SizedBox.shrink();
    final hue = _picking ? _pickedHue : account.tintHue;
    final accent = accountTintAccent(hue);

    return PressPulse(
      child: StickerPaper(
        id: ('account', account.id),
        accent: accent,
        tint: accountTintSurface(hue),
        strip: StickerStrip(
          accent: accent,
          label: AppStrings.of(context).account,
        ),
        child: NotebookPressable(
          key: ValueKey('account_card_${account.id}'),
          onTap: () => _open(account),
          borderRadius: BorderRadius.zero,
          pulse: false,
          feel: PressFeel.card,
          child: Padding(
            padding: const EdgeInsets.all(AccountCard._bodyInset),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: AccountCardHeader(
                    account: account,
                    accent: accent,
                    picker: _picking
                        ? AccountTintStrip(
                            hue: _pickedHue,
                            onChanged: (value) =>
                                setState(() => _pickedHue = value),
                            onDone: () => _savePicked(account),
                          )
                        : null,
                    onAvatarTap: () => _togglePicker(account),
                  ),
                ),
                const SizedBox(height: 8),
                AccountContents(account: account),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
