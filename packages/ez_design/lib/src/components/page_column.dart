import 'package:flutter/widgets.dart';

/// Содержимое страницы по центру широкого экрана, а не во всю его ширину.
class PageColumn extends StatelessWidget {
  const PageColumn({required this.child, super.key});

  /// Шире строку уже неудобно вести глазами.
  static const maxWidth = 760.0;

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        // Высоту задаёт содержимое: колонкой пользуются и внутри прокрутки.
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      );
}
