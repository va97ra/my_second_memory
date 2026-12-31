import 'dart:async';

import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../navigation/page_navigation.dart';
import '../../memory_items/memory_items.dart';
import '../../recurrence/recurrence.dart';
import '../../shift_schedules/shift_schedules.dart';
import '../state/calendar_view.dart';
import '../state/calendar_visited_day.dart';
import 'calendar_page_turning.dart';
import 'calendar_zoom_handling.dart';
import 'widgets/calendar_header.dart';
import 'widgets/calendar_loading_view.dart';
import 'widgets/calendar_month_pages.dart';
import 'widgets/calendar_year_geometry.dart';
import 'widgets/calendar_zoom_transition.dart';

/// Календарь: страница месяца, которую листают стрелками и пальцем, а щипком
/// сводят к году.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen>
    with TickerProviderStateMixin, CalendarPageTurning, CalendarZoomHandling {
  /// Ниже этого сетка месяца нечитаема, и страница уходит в прокрутку.
  static const _shortPanelHeight = 600.0;

  @override
  CalendarView view = CalendarView(month: DateTime.now());

  /// Готовые страницы месяца и года. Щипок перестраивает экран, а самим
  /// страницам в нём меняться незачем.
  final _built = <bool, (Object, Widget)>{};

  @override
  void initState() {
    super.initState();
    // На телефоне открытый день заменяет календарь. Вернулись — тот же месяц,
    // и линза ещё на том дне, откуда он раскрылся.
    final visited = ref.read(calendarVisitedDayProvider);
    if (visited == null) return;
    view = CalendarView(month: visited);
    unawaited(_returnLens());
  }

  @override
  void dispose() {
    disposePageTurn();
    disposeZoom();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    final loadState = ref.watch(memoryItemsLoadProvider);
    final schedules = ref.watch(shiftSchedulesControllerProvider);
    ref.watch(recurrenceLoadProvider);

    if (loadState.isLoading || loadState.hasError) {
      return CalendarLoadingView(
        header: _header(locale, const []),
        isLoading: loadState.isLoading,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isLandscape = constraints.maxWidth > constraints.maxHeight;
        // В низком ландшафте страница не помещается целиком, поэтому экран
        // прокручивается — и с месяцем, и с годом: раскладка не меняется
        // посреди щипка.
        final needsScroll = isLandscape &&
            constraints.maxHeight < notebookHeaderHeight + _shortPanelHeight;
        final panel = _panel(locale, scrolls: needsScroll);
        final header = _header(locale, schedules);

        return WarmGradientBackground(
          child: PageTurnFrame(
            key: sheet,
            child: needsScroll
                ? CustomScrollView(
                    key: const ValueKey('calendar_landscape_scroll'),
                    physics: const ClampingScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(child: header),
                      SliverToBoxAdapter(
                        child:
                            SizedBox(height: _shortPanelHeight, child: panel),
                      ),
                    ],
                  )
                : Column(children: [header, Expanded(child: panel)]),
          ),
        );
      },
    );
  }

  Widget _header(String locale, List<ShiftSchedule> schedules) =>
      CalendarHeader(
        visibleMonth: view.month,
        showsYear: view.showsYear,
        locale: locale,
        schedules: schedules,
        onToday: view.showsYear ? openTodayMonth : goToToday,
        onChangeMonth: changeMonth,
      );

  Widget _panel(String locale, {required bool scrolls}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final geometry = CalendarYearGeometry(constraints.biggest);
        final zooming = zoomMonth;
        final showsYear = view.showsYear;
        return PageSwipeArea(
          key: const ValueKey('calendar_month_swipe_area'),
          onHorizontalSwipe: isZooming ? null : step,
          sheet: sheet,
          // В прокручиваемом ландшафте вертикальный жест принадлежит прокрутке.
          onVerticalSwipe: scrolls ? null : changeYear,
          onPinchUpdate: (scale) => pinchUpdate(scale, geometry),
          onPinchEnd: pinchEnd,
          child: CalendarZoomTransition(
            zoom: zoom,
            month: zooming?.month,
            monthPage: isZooming || !showsYear
                ? _pages(locale, zooming ?? view.month, showsYear: false)
                : null,
            yearPage: isZooming || showsYear
                ? _pages(locale, view.month, showsYear: true)
                : null,
          ),
        );
      },
    );
  }

  /// Страница месяца или года. Уходящая страница есть только у листания:
  /// у перехода масштаба свои две страницы.
  Widget _pages(String locale, DateTime month, {required bool showsYear}) {
    final outgoing = isZooming ? null : outgoingMonth;
    final of = (locale, month, outgoing, slideDirection);
    if (_built[showsYear] case (final Object known, final Widget page)
        when known == of) {
      return page;
    }
    final page = CalendarMonthPages(
      locale: locale,
      visibleMonth: month,
      outgoingMonth: outgoing,
      animation: yearSlide,
      direction: slideDirection,
      showsYear: showsYear,
      onSelectDate: _openDay,
      onOpenMonth: openMonth,
    );
    _built[showsYear] = (of, page);
    return page;
  }

  /// День свернулся под линзу — она едет домой, на сегодняшний.
  Future<void> _returnLens() async {
    await PageMotionScope.maybeOf(context)?.settled;
    if (mounted) ref.read(calendarVisitedDayProvider.notifier).goHome();
  }

  Future<void> _openDay(DateTime date) async {
    final day = DateTime(date.year, date.month, date.day);
    final location =
        '/calendar/day?date=${DateFormat('yyyy-MM-dd').format(day)}';
    final month = CalendarView(month: day);

    // На Windows день открывается поверх календаря, поэтому месяц
    // переносится уже после возвращения.
    if (!kIsWeb && Theme.of(context).platform == TargetPlatform.windows) {
      await context.openPage(location);
      if (!mounted) return;
      if (view != month) setState(() => view = month);
      await _returnLens();
      return;
    }
    if (view != month) setState(() => view = month);
    await context.goToPage(location);
  }
}
