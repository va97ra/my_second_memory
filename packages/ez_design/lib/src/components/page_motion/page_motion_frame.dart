import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../press_feedback.dart';
import 'hung_sheet.dart';
import 'page_motion.dart';
import 'page_motion_coordinator.dart';
import 'page_motion_stage.dart';
import 'page_snapshot.dart';
import 'press_origin.dart';
import 'sheet_flight.dart';

/// Место, где страницы сменяют друг друга: сдвигаются, раскрываются и
/// сворачиваются. Новая страница живая с первого кадра, от старой остаётся
/// снимок.
class PageMotionFrame extends StatefulWidget {
  const PageMotionFrame({required this.child, super.key});

  final Widget child;

  @override
  State<PageMotionFrame> createState() => PageMotionFrameState();
}

class PageMotionFrameState extends State<PageMotionFrame>
    with SingleTickerProviderStateMixin {
  /// Столько кадров проходит, пока видеочип дорисует первый: движок не держит в
  /// очереди больше двух.
  static const _framesToSettle = 3;
  static const _shiftTime = Duration(milliseconds: 240);
  static const _openTime = Duration(milliseconds: 310);
  static const _closeTime = Duration(milliseconds: 250);

  final GlobalKey _page = GlobalKey();
  late final AnimationController _progress = AnimationController(vsync: this);

  PageMotion? _motion;
  ui.Image? _leaving;
  ui.Image? _ground;
  Rect? _window;

  SheetFlight? _flight;

  /// Новая страница рисуется в первый раз, а сверху ещё стоит снимок старой.
  bool _covered = false;
  PageMotionCoordinator? _coordinator;

  /// На что нажали последним.
  PressTarget? _touched;

  /// Откуда раскрылись открытые сейчас страницы, верхняя — последняя.
  final _origins = <PressTarget?>[];

  /// Номер движения: прерванное узнаёт по нему, что оно уже не последнее.
  int _turn = 0;

  bool get isMoving => _motion != null;

  Completer<void>? _still;

  /// Дожидается, пока страница встанет на место.
  Future<void> get settled =>
      isMoving ? (_still ??= Completer<void>()).future : Future<void>.value();

  /// Меняет страницу через [switchContent]. Нажатие во время движения не
  /// теряется: прежнее движение заканчивается сразу, и начинается новое.
  Future<void> move(PageMotion motion, VoidCallback switchContent) async {
    _cut();
    final turn = ++_turn;
    _coordinator = PageMotionCoordinatorScope.maybeOf(context)
      ?..takeOver(this, onCut: _cut);

    final origin = _originOf(motion);
    final sheet = origin?.sheet;
    final leaving =
        MediaQuery.disableAnimationsOf(context) ? null : snapshotOf(_page);
    if (leaving == null) {
      switchContent();
      _releaseCoordinator();
      return;
    }
    // Листок или лист на уходящей странице: потом спросить будет не у кого.
    final from = switch (motion) {
      PageMotion.open when sheet != null => hungSheetOn(_page, sheet),
      _ => null,
    };
    final landing = motion == PageMotion.close ? SheetLanding.on(_page) : null;
    _progress
      ..value = 0
      ..duration = switch (motion) {
        PageMotion.open => _openTime,
        PageMotion.close => _closeTime,
        _ => _shiftTime,
      };
    setState(() {
      _motion = motion;
      _leaving = leaving;
      _ground = motion.isShift ? null : groundUnder(_page);
      _window = origin?.rect;
      _covered = sheet != null;
    });
    switchContent();
    try {
      // Первый кадр новой страницы самый тяжёлый: движение ждёт его, а не
      // проскакивает начало.
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || turn != _turn) {
        _discard(from);
        return;
      }
      if (sheet != null) {
        _takeOff(sheet, from, landing);
        // Снимки обеих страниц рисуются на первом кадре полёта. Пока видеочип
        // занят ими, листок ждёт на месте: иначе очередь кадров забивается, и
        // весь полёт идёт впритык.
        for (var i = 0; i < _framesToSettle; i++) {
          await WidgetsBinding.instance.endOfFrame;
          if (!mounted || turn != _turn) return;
        }
      }
      await _progress.forward().orCancel;
    } on TickerCanceled {
      return;
    }
    if (mounted && turn == _turn) _cut();
  }

  /// Снимает листок со стены или вешает обратно. Если его там уже нет —
  /// удалили или он уехал за край, — страница просто сворачивается.
  void _takeOff(Object sheet, HungSheet? from, SheetPlace? landing) {
    final closing = _motion == PageMotion.close;
    final hung = closing ? hungSheetOn(_page, sheet) : from;
    final desk = closing ? _leaving : snapshotOf(_page);
    if (hung == null || desk == null) {
      _discard(hung);
      if (!closing) desk?.dispose();
      setState(() => _covered = false);
      return;
    }
    _progress.duration = paperRustle;
    PressFeedbackScope.of(context)?.press(PressFeel.page);
    setState(() {
      if (!closing) _leaving?.dispose();
      _leaving = null;
      _covered = false;
      _flight = SheetFlight(
        pin: hung.pin,
        wall: hung.wall,
        face: hung.face,
        shade: hung.shade,
        desk: desk,
        card: hung.place,
        landing: (closing ? landing : SheetLanding.on(_page))?.seen,
        closing: closing,
      );
    });
  }

  void _discard(HungSheet? hung) {
    hung?.wall.dispose();
    hung?.face.dispose();
    hung?.shade.dispose();
  }

  /// Ставит новую страницу на место, не доигрывая движение.
  void _cut() {
    if (!isMoving) return;
    _progress.stop();
    setState(_clear);
    _releaseCoordinator();
  }

  PressTarget? _originOf(PageMotion motion) {
    switch (motion) {
      case PageMotion.open:
        final origin = _touched;
        _touched = null;
        _origins.add(origin);
        return origin;
      case PageMotion.close:
        return _origins.isEmpty ? null : _origins.removeLast();
      case PageMotion.toNextSection || PageMotion.toPreviousSection:
        // Разделы открытых страниц не помнят: возвращаться будет некуда.
        _origins.clear();
        return null;
    }
  }

  void _remember(PointerDownEvent event) {
    // Листок почти лёг или уже висит и качается: ждать его незачем.
    if (_flight?.yields(_progress.value) ?? false) _cut();
    final box = context.findRenderObject();
    if (box is RenderBox) _touched = PressOrigin.under(event, box);
  }

  void _clear() {
    _leaving?.dispose();
    _ground?.dispose();
    _flight?.dispose();
    _leaving = null;
    _ground = null;
    _flight = null;
    _covered = false;
    _window = null;
    _motion = null;
    _still?.complete();
    _still = null;
  }

  void _releaseCoordinator() {
    _coordinator?.release(this);
    _coordinator = null;
  }

  @override
  void dispose() {
    _progress.dispose();
    _clear();
    _releaseCoordinator();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageMotionScope(
        frame: this,
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: _remember,
          child: PageMotionStage(
            motion: _motion,
            progress: _progress,
            leaving: _leaving,
            ground: _ground,
            window: _window,
            flight: _flight,
            covered: _covered,
            child: RepaintBoundary(key: _page, child: widget.child),
          ),
        ),
      );
}

/// Доступ к движению страниц для тех, кто на них.
class PageMotionScope extends InheritedWidget {
  const PageMotionScope({
    required this.frame,
    required super.child,
    super.key,
  });

  final PageMotionFrameState frame;

  static PageMotionFrameState? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PageMotionScope>()?.frame;

  @override
  bool updateShouldNotify(PageMotionScope oldWidget) =>
      oldWidget.frame != frame;
}
