import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/app_hints_provider.dart';
import '../page_hint_button.dart';
import 'app_back_button.dart';

/// Шапка страницы: название и живая строка слева, кнопки справа.
///
/// Сведения — либо [title] с [live], либо своя сборка [center] на основе
/// [NotebookHeaderTitle].
class MainPageHeader extends ConsumerWidget {
  const MainPageHeader({
    this.title,
    this.live,
    this.center,
    this.backLocation,
    this.hint,
    this.actions = const [],
    this.last,
    this.rowKey,
    super.key,
  }) : assert((title == null) != (center == null));

  final String? title;

  /// Что сейчас важно на этой странице, одной фразой.
  final String? live;
  final Widget? center;

  /// Куда ведёт «назад». Только у вложенных страниц: разделы и инструменты
  /// открывают с панелей, и возвращаться с них некуда.
  final String? backLocation;

  /// Что можно сделать на этой странице. Выключенные подсказки убирают кнопку
  /// совсем, и название занимает её место.
  final String? hint;

  /// Кнопки слева от подсказки.
  final List<Widget> actions;

  /// Кнопка у самого края: главная кнопка страницы или стрелка «вперёд».
  final Widget? last;
  final Key? rowKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showHint = hint != null && ref.watch(appHintsProvider);
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: notebookHeaderInset),
        child: NotebookPageHeader(
          rowKey: rowKey,
          back: backLocation == null
              ? null
              : AppBackButton(fallbackLocation: backLocation),
          buttons: [
            ...actions,
            if (showHint) PageHintButton(hint: hint!),
            if (last case final last?) last,
          ],
          child: center ??
              NotebookHeaderTitle(
                title: Text(title!),
                live: live == null ? null : Text(live!),
              ),
        ),
      ),
    );
  }
}
