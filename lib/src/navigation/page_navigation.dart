import 'dart:async';

import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

abstract interface class _PageBackController {
  Future<void> pop<T>(T? result);

  Future<bool> prepareForRouteReplacement();
}

class _PageBackMarker extends InheritedWidget {
  const _PageBackMarker({
    required this.controller,
    required super.child,
  });

  final _PageBackController controller;

  static _PageBackController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<_PageBackMarker>()
        ?.controller;
  }

  @override
  bool updateShouldNotify(_PageBackMarker oldWidget) =>
      oldWidget.controller != controller;
}

/// Стрелка «назад» в шапке и системная кнопка Android закрывают страницу
/// одинаково: она сворачивается туда, откуда раскрылась.
class PageBackScope extends StatefulWidget {
  const PageBackScope({
    required this.child,
    this.fallbackLocation,
    super.key,
  });

  final Widget child;
  final String? fallbackLocation;

  @override
  State<PageBackScope> createState() => _PageBackScopeState();
}

class _PageBackScopeState extends State<PageBackScope>
    implements _PageBackController {
  bool _allowPop = false;
  bool _handlingPop = false;

  @override
  Future<bool> prepareForRouteReplacement() async {
    if (!mounted || _handlingPop) return false;
    return _canLeave();
  }

  Future<bool> _canLeave() async {
    if (!_allowPop) {
      setState(() => _allowPop = true);
      await WidgetsBinding.instance.endOfFrame;
    }
    if (!mounted) return false;
    // Снять свой запрет недостаточно. Во время сохранения PIN или архива
    // PopScope самого экрана не разрешает ни pop, ни замену адреса.
    final route = ModalRoute.of(context);
    if (route?.isCurrent == false ||
        route?.popDisposition == RoutePopDisposition.doNotPop) {
      setState(() => _allowPop = false);
      return false;
    }
    return true;
  }

  @override
  Future<void> pop<T>(T? result) async {
    final navigatorCanPop = Navigator.of(context).canPop();
    if (_handlingPop ||
        !mounted ||
        (!navigatorCanPop && widget.fallbackLocation == null)) {
      return;
    }
    _handlingPop = true;
    if (!await _canLeave() || !mounted) {
      _handlingPop = false;
      return;
    }

    final frame = PageMotionScope.maybeOf(context);
    if (frame == null) {
      if (navigatorCanPop) {
        context.pop<T>(result);
      } else {
        context.go(widget.fallbackLocation!);
      }
      return;
    }

    await frame.move(
      PageMotion.close,
      () {
        if (navigatorCanPop) {
          context.pop<T>(result);
        } else {
          context.go(widget.fallbackLocation!);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final navigatorCanPop = Navigator.of(context).canPop();
    final hasFallback = widget.fallbackLocation != null;
    // Обёртка одна и та же, пока страница жива. Когда поверх неё открывают
    // другую, навигатору становится куда вернуться, и ответ `canPop` меняется.
    // Будь обёртки разными, Flutter выбросил бы страницу и построил заново: с
    // ней пропали бы прокрутка и всё, что на ней выбрали.
    return PopScope<Object?>(
      canPop: !navigatorCanPop || _allowPop,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && navigatorCanPop) unawaited(pop(result));
      },
      child: _PageBackMarker(
        controller: this,
        child: hasFallback
            ? BackButtonListener(
                onBackButtonPressed: _returnToFallback,
                child: widget.child,
              )
            : widget.child,
      ),
    );
  }

  /// Страница открыта первой, вернуться по навигатору некуда: ведёт на
  /// запасной адрес. В остальных случаях «Назад» обрабатывает навигатор.
  Future<bool> _returnToFallback() async {
    if (!mounted || Navigator.of(context).canPop()) return false;
    // Диалог над страницей первым получает системную кнопку.
    if (ModalRoute.isCurrentOf(context) != true) return false;
    await pop<Object?>(null);
    return true;
  }
}

extension PageNavigation on BuildContext {
  /// Открывает страницу вместо нынешней: дорогу назад знает она сама.
  Future<void> goToPage(
    String location, {
    Object? extra,
    PageMotion motion = PageMotion.open,
  }) async {
    final backController = _PageBackMarker.maybeOf(this);
    if (backController != null &&
        !await backController.prepareForRouteReplacement()) {
      return;
    }
    if (!mounted) return;

    final frame = PageMotionScope.maybeOf(this);
    if (frame == null) {
      go(location, extra: extra);
      return;
    }
    await frame.move(motion, () => go(location, extra: extra));
  }

  /// Открывает страницу поверх нынешней.
  Future<T?> openPage<T extends Object?>(
    String location, {
    Object? extra,
  }) async {
    final frame = PageMotionScope.maybeOf(this);
    if (frame == null) return push<T>(location, extra: extra);

    late Future<T?> result;
    await frame.move(
      PageMotion.open,
      () {
        result = push<T>(location, extra: extra);
      },
    );
    return result;
  }

  /// Закрывает страницу: она сворачивается туда, откуда раскрылась.
  Future<void> closePage<T extends Object?>([T? result]) async {
    final backController = _PageBackMarker.maybeOf(this);
    if (backController != null) {
      await backController.pop(result);
      return;
    }

    final frame = PageMotionScope.maybeOf(this);
    if (frame == null) {
      pop<T>(result);
      return;
    }
    await frame.move(
      PageMotion.close,
      () => pop<T>(result),
    );
  }
}
