import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/calendar_view.dart';
import 'calendar_screen.dart';

/// Листание календаря. Соседний месяц — следующий лист: его переворачивают
/// стрелкой и пальцем. Год дальше, и к нему страница уезжает вверх или вниз.
///
/// Пока страница уезжает к другому году, [outgoingMonth] держит ту, что
/// уходит; между переходами он `null`.
mixin CalendarPageTurning on ConsumerState<CalendarScreen>, TickerProvider {
  /// Лист месяца.
  final GlobalKey<PageTurnFrameState> sheet = GlobalKey();

  late final AnimationController yearSlide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
  );

  DateTime? outgoingMonth;

  /// `1` — следующий год, `-1` — предыдущий.
  int slideDirection = 1;

  CalendarView get view;
  set view(CalendarView value);

  /// Идёт переход масштаба: листание его не перебивает.
  bool get isZooming;

  bool get isTurningPage =>
      yearSlide.isAnimating || (sheet.currentState?.isTurning ?? false);

  void disposePageTurn() => yearSlide.dispose();

  /// Меняет страницу под листом.
  void step(int offset) => setState(() => view = view.step(offset));

  void changeMonth(int offset) => _turnTo(
        forward: offset > 0,
        switchContent: () => step(offset),
      );

  void goToToday() {
    final target = view.zoomInto(DateTime.now());
    if (target == view) return;
    _turnTo(
      forward: target.month.isAfter(view.month),
      switchContent: () => setState(() => view = target),
    );
  }

  void _turnTo({required bool forward, required VoidCallback switchContent}) {
    if (isTurningPage || isZooming) return;
    sheet.currentState?.turn(
      direction:
          forward ? PageTurnDirection.forward : PageTurnDirection.backward,
      switchContent: switchContent,
    );
  }

  void changeYear(int offset) {
    final target = view.stepYear(offset);
    if (isTurningPage || isZooming || target == view) return;

    final outgoing = view.month;
    setState(() {
      outgoingMonth = outgoing;
      view = target;
      slideDirection = offset.sign;
    });
    yearSlide.forward(from: 0).whenComplete(() {
      if (!mounted || outgoingMonth != outgoing) return;
      setState(() => outgoingMonth = null);
      yearSlide.value = 0;
    });
  }
}
