import 'package:flutter/material.dart';

import '../themes/app_section.dart';

/// Отступ содержимого шапки от края страницы.
const double notebookHeaderInset = 12;

/// Зазор между кнопками шапки.
const double notebookHeaderGap = 5;

/// Наименьшая высота шапки: ниже неё кнопкам тесно.
const double notebookHeaderHeight = 64;

/// Шапка страницы: слева крупно, что это за страница, справа кнопки.
///
/// Лежит прямо на коже, без карточки: здесь ярче всего свет раздела.
class NotebookPageHeader extends StatelessWidget {
  const NotebookPageHeader({
    required this.child,
    this.back,
    this.buttons = const [],
    this.rowKey,
    super.key,
  });

  /// Обычно [NotebookHeaderTitle].
  final Widget child;

  /// Клавиша «назад», если страница вложенная.
  final Widget? back;

  /// Кнопки справа, последняя стоит у самого края.
  final List<Widget> buttons;
  final Key? rowKey;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        key: rowKey,
        constraints: const BoxConstraints(minHeight: notebookHeaderHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            children: [
              if (back case final back?) ...[back, const SizedBox(width: 10)],
              Expanded(child: child),
              for (final button in buttons)
                Padding(
                  padding: const EdgeInsets.only(left: notebookHeaderGap),
                  child: button,
                ),
            ],
          ),
        ),
      );
}

/// Название страницы и живая строка под ним: что сейчас важно на этой
/// странице. Строка написана цветом раздела.
class NotebookHeaderTitle extends StatelessWidget {
  const NotebookHeaderTitle({required this.title, this.live, super.key});

  final Widget title;
  final Widget? live;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MediaQuery.withClampedTextScaling(
      // Крупный системный шрифт уважается, пока название не выталкивает кнопки.
      maxScaleFactor: 1.35,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Длинное название ужимается, а не обрывается многоточием.
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: DefaultTextStyle.merge(
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  height: 1.15,
                ),
                maxLines: 1,
                child: title,
              ),
            ),
            if (live case final live?) ...[
              const SizedBox(height: 2),
              DefaultTextStyle.merge(
                style: theme.textTheme.bodySmall?.copyWith(
                  color: SectionScope.of(context).ink(context),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                child: live,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
