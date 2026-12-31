import 'package:ez_design/ez_design.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'app_destination.dart';

/// Что делает нажатие на панель.
///
/// Оболочка занята разметкой: две панели и страница между ними. Куда ведёт
/// кнопка, как туда переходят — сменой адреса, маршрутом поверх страницы или
/// подменой открытого инструмента — и в какую сторону при этом сдвигается
/// страница, знает этот объект.
///
/// Адрес он меняет напрямую через [router], а не через `BuildContext`: панели
/// живут выше навигатора, и обычные расширения контекста там его не находят.
/// Живёт объект одну сборку: своего состояния у него нет, только доступ к
/// чужому.
class ShellNavigation {
  const ShellNavigation({
    required this.router,
    required this.frame,
    required this.destinations,
    required this.tools,
    required this.panelIndex,
    required this.toolIndex,
  });

  final GoRouter router;

  /// Место, где сменяются страницы. Пока его нет в дереве, адрес меняется без
  /// движения.
  final GlobalKey<PageMotionFrameState> frame;

  final List<AppDestination> destinations;
  final List<AppDestination> tools;

  /// Открытый пункт нижней панели: и под инструментом он остаётся прежним.
  final int panelIndex;

  /// Открытый инструмент верхней панели, если он открыт.
  final int? toolIndex;

  /// Пункт нижней панели. Вкладка сменяется адресом — вкладки помнят своё
  /// состояние сами; всё остальное открывается поверх страницы, чтобы туда
  /// можно было вернуться назад.
  void select(int index) {
    final destination = destinations[index];
    _move(
      // Нажали на свой же раздел, стоя внутри него, — вложенная страница
      // закрывается.
      toolIndex == null && index == panelIndex
          ? PageMotion.close
          : _towards(index, from: toolIndex == null ? panelIndex : _tools),
      () {
        if (destination.isBranch) {
          router.go(destination.location);
        } else {
          router.push<void>(destination.location);
        }
      },
    );
  }

  /// Инструмент верхней панели. Открытый инструмент сменяется другим на
  /// месте, чтобы возврат вёл на страницу, а не на прошлый инструмент. Второе
  /// нажатие на открытый возвращает туда, откуда его открыли.
  void selectTool(int index) {
    final open = toolIndex;
    if (index == open) {
      if (router.canPop()) _move(PageMotion.toPreviousSection, router.pop);
      return;
    }
    final location =
        '${tools[index].location}?panel=${destinations[panelIndex].id}';
    _move(
      _towards(index, from: open ?? -1),
      () => open == null
          ? router.push<void>(location)
          : router.pushReplacement<void>(location),
    );
  }

  /// Инструменты стоят дальше любого раздела: уход из них — шаг назад.
  static const _tools = 1 << 16;

  PageMotion _towards(int index, {required int from}) =>
      index > from ? PageMotion.toNextSection : PageMotion.toPreviousSection;

  void _move(PageMotion motion, VoidCallback go) {
    final page = frame.currentState;
    if (page == null) {
      go();
    } else {
      page.move(motion, go);
    }
  }
}
