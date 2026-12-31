import 'package:flutter/widgets.dart';

/// Общий задник страниц: кожа и свет на ней. Он стоит на месте, пока страницы
/// на нём сдвигаются, раскрываются и переворачиваются.
///
/// По ключу движение снимает кусок задника под своей страницей.
class PageGround extends InheritedWidget {
  const PageGround({required this.boundary, required super.child, super.key});

  final GlobalKey boundary;

  static GlobalKey? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PageGround>()?.boundary;

  @override
  bool updateShouldNotify(PageGround oldWidget) =>
      oldWidget.boundary != boundary;
}
