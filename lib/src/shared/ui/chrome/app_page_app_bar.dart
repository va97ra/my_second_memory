import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/app_hints_provider.dart';
import '../page_hint_button.dart';
import 'app_back_button.dart';

/// Шапка вложенной страницы: стрелка «назад», название и действия. Тот же
/// ряд, что у главных страниц, только стоит на месте и не прокручивается.
class AppPageAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const AppPageAppBar({
    required this.title,
    this.live,
    this.fallbackLocation,
    this.onBack,
    this.hint,
    this.actions = const [],
    this.last,
    this.bottom,
    super.key,
  }) : assert(fallbackLocation != null || onBack != null);

  final Widget title;
  final Widget? live;
  final String? fallbackLocation;
  final VoidCallback? onBack;
  final String? hint;

  /// Кнопки слева от подсказки.
  final List<Widget> actions;

  /// Кнопка у самого края.
  final Widget? last;
  final PreferredSizeWidget? bottom;

  @override
  Size get preferredSize => Size.fromHeight(
        notebookHeaderHeight + (bottom?.preferredSize.height ?? 0),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showHint = hint != null && ref.watch(appHintsProvider);
    return AppBar(
      toolbarHeight: notebookHeaderHeight,
      automaticallyImplyLeading: false,
      titleSpacing: notebookHeaderInset,
      centerTitle: false,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      title: NotebookPageHeader(
        back: AppBackButton(
          fallbackLocation: fallbackLocation,
          onPressed: onBack,
        ),
        buttons: [
          ...actions,
          if (showHint) PageHintButton(hint: hint!),
          if (last case final last?) last,
        ],
        // Высота здесь одна, поэтому лишнее ужимается, а не вылезает.
        child: FittedHeaderTitle(
          child: NotebookHeaderTitle(title: title, live: live),
        ),
      ),
      bottom: bottom,
    );
  }
}

/// Держит название в высоту шапки при самом крупном шрифте.
class FittedHeaderTitle extends StatelessWidget {
  const FittedHeaderTitle({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => SizedBox(
          height: notebookHeaderHeight,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: SizedBox(width: box.maxWidth, child: child),
          ),
        ),
      );
}
