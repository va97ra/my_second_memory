import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:ez_design/ez_design.dart';
import 'package:ez_design/src/components/page_turn/page_turn_painter.dart';
import 'package:ezhednevnik_v2/src/navigation/page_route.dart';
import 'package:ezhednevnik_v2/src/navigation/page_navigation.dart';

void main() {
  const sheet = ValueKey('page_turn_sheet');

  testWidgets('повторное нажатие не прерывает переворот листа', (tester) async {
    final frameKey = GlobalKey<PageTurnFrameState>();
    var page = 'source';
    await tester.pumpWidget(MaterialApp(
      home: StatefulBuilder(
        builder: (context, setState) => PageTurnFrame(
          key: frameKey,
          child: TextButton(
            onPressed: () => setState(() => page = 'target'),
            child: Text(page),
          ),
        ),
      ),
    ));
    await tester.pump();

    final first = frameKey.currentState!.turn(
      direction: PageTurnDirection.forward,
      switchContent:
          tester.widget<TextButton>(find.byType(TextButton)).onPressed!,
    );
    final second = await frameKey.currentState!.turn(
      direction: PageTurnDirection.forward,
      switchContent: () => fail('второй лист не должен начаться'),
    );
    expect(second, isFalse);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(sheet), findsOneWidget);
    expect(find.text('target'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(await first, isTrue);
    expect(find.byKey(sheet), findsNothing);
  });

  testWidgets('сквозь лист не видно страницы под ним', (tester) async {
    _phone(tester);
    const under = Color(0xFF0066FF);
    final scene = GlobalKey();
    final frameKey = GlobalKey<PageTurnFrameState>();
    late StateSetter setHostState;
    var turned = false;
    await tester.pumpWidget(MaterialApp(
      home: RepaintBoundary(
        key: scene,
        child: StatefulBuilder(builder: (context, setState) {
          setHostState = setState;
          return PageTurnFrame(
            key: frameKey,
            child: ColoredBox(color: turned ? under : Colors.red),
          );
        }),
      ),
    ));
    await tester.pump();

    final turn = frameKey.currentState!.turn(
      direction: PageTurnDirection.forward,
      switchContent: () => setHostState(() => turned = true),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 230));

    final painter = tester
        .widget<CustomPaint>(find.descendant(
          of: find.byKey(sheet),
          matching: find.byType(CustomPaint),
        ))
        .painter! as PageTurnPainter;
    const size = Size(360, 640);
    final geometry = PageSheetGeometry(size, painter.progress.value);
    // Посередине высоты сгиб стоит ровно в fold.
    final edge = geometry.fold + geometry.radius;
    expect(edge, inInclusiveRange(40, 330), reason: 'лист на полпути');
    final pixels = await _pixels(tester, scene);
    for (var x = 0; x < edge - 12; x++) {
      expect(pixels(x, 320), isNot(under), reason: 'x = $x');
    }

    await tester.pumpAndSettle();
    expect(await turn, isTrue);
    expect((await _pixels(tester, scene))(180, 320), under);
  });

  testWidgets('лист идёт за пальцем и ложится обратно, если его отпустили',
      (tester) async {
    _phone(tester);
    var day = 10;
    await tester.pumpWidget(MaterialApp(
      home: StatefulBuilder(
        builder: (context, setState) => PageLeaves(
          onStep: (step) => setState(() => day += step),
          child: ColoredBox(
            color: Colors.white,
            child: Center(child: Text('день $day')),
          ),
        ),
      ),
    ));
    await tester.pump();

    final little = await tester.startGesture(const Offset(300, 320));
    for (var i = 0; i < 5; i++) {
      await little.moveBy(const Offset(-12, 0));
      await tester.pump(const Duration(milliseconds: 60));
    }
    expect(find.byKey(sheet), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
    await little.up();
    await tester.pumpAndSettle();
    expect(find.text('день 10'), findsOneWidget);

    final whole = await tester.startGesture(const Offset(330, 320));
    for (var i = 0; i < 10; i++) {
      await whole.moveBy(const Offset(-24, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await whole.up();
    await tester.pumpAndSettle();
    expect(find.text('день 11'), findsOneWidget);
    expect(find.byKey(sheet), findsNothing);
  });

  testWidgets('страница раскрывается из нажатого места и сворачивается туда же',
      (tester) async {
    _phone(tester);
    const card = Rect.fromLTWH(40, 400, 100, 60);
    const home = Color(0xFF1267D6);
    const editor = Color(0xFFD62828);
    final scene = GlobalKey();
    final router = GoRouter(routes: [
      GoRoute(
        path: '/',
        pageBuilder: (context, state) => appPage(
          context: context,
          state: state,
          child: ColoredBox(
            color: home,
            child: Stack(children: [
              Positioned.fromRect(
                rect: card,
                child: Builder(
                  builder: (context) => NotebookPressable(
                    key: const ValueKey('card'),
                    onTap: () => context.openPage<void>('/editor'),
                    child: const ColoredBox(color: Colors.white),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
      GoRoute(
        path: '/editor',
        pageBuilder: (context, state) => appPage(
          context: context,
          state: state,
          child: ColoredBox(
            color: editor,
            child: Center(
              child: Builder(
                builder: (context) => TextButton(
                  key: const ValueKey('leave'),
                  onPressed: context.closePage,
                  child: const Text('leave'),
                ),
              ),
            ),
          ),
        ),
      ),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(
      theme: ThemeData(platform: TargetPlatform.android),
      routerConfig: router,
      builder: (context, child) => RepaintBoundary(
        key: scene,
        child: PageMotionFrame(child: child!),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('card')));
    await _motionStarts(tester);
    await tester.pump(const Duration(milliseconds: 60));
    final opening = await _pixels(tester, scene);
    // Точный цвет чуть темнее: на край падает тень раскрывающегося листа.
    expect(
      opening(340, 20).r,
      lessThan(0.2),
      reason: 'край ещё за прежней страницей',
    );
    await tester.pumpAndSettle();
    expect((await _pixels(tester, scene))(340, 20), editor);

    await tester.tap(find.byKey(const ValueKey('leave')));
    await _motionStarts(tester);
    await tester.pump(const Duration(milliseconds: 250));
    final closing = await _pixels(tester, scene);
    expect(closing(340, 20), home, reason: 'край уже освободился');
    await tester.pumpAndSettle();
    expect((await _pixels(tester, scene))(340, 20), home);
    expect(find.text('leave'), findsNothing);
  });

  testWidgets('нажатие во время движения не теряется', (tester) async {
    _phone(tester);
    final frameKey = GlobalKey<PageMotionFrameState>();
    final sheetKey = GlobalKey<PageTurnFrameState>();
    final coordinator = PageMotionCoordinator();
    addTearDown(coordinator.dispose);
    late StateSetter setHostState;
    var page = 0;
    void go(int next) => setHostState(() => page = next);
    await tester.pumpWidget(MaterialApp(
      home: PageMotionCoordinatorScope(
        coordinator: coordinator,
        child: PageMotionFrame(
          key: frameKey,
          child: StatefulBuilder(builder: (context, setState) {
            setHostState = setState;
            return PageTurnFrame(key: sheetKey, child: Text('$page'));
          }),
        ),
      ),
    ));
    await tester.pump();

    // Сначала прерывается переворот листа, потом сдвиг раздела.
    unawaited(sheetKey.currentState!.turn(
      direction: PageTurnDirection.forward,
      switchContent: () => go(1),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    for (final next in [2, 3]) {
      unawaited(
        frameKey.currentState!.move(PageMotion.toNextSection, () => go(next)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('$next'), findsOneWidget);
      expect(find.byKey(sheet), findsNothing);
      expect(frameKey.currentState!.isMoving, isTrue);
    }
    await tester.pumpAndSettle();
    expect(find.text('3'), findsOneWidget);
    expect(frameKey.currentState!.isMoving, isFalse);
    expect(coordinator.isBusy, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('выключенные в системе анимации меняют страницу сразу',
      (tester) async {
    final frameKey = GlobalKey<PageMotionFrameState>();
    var switched = false;
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: PageMotionFrame(
          key: frameKey,
          child: const ColoredBox(color: Colors.white),
        ),
      ),
    ));
    await frameKey.currentState!
        .move(PageMotion.toNextSection, () => switched = true);
    expect(switched, isTrue);
    expect(frameKey.currentState!.isMoving, isFalse);
  });

  testWidgets('route fade-through never paints two readable pages together',
      (tester) async {
    final incoming = AnimationController(vsync: tester);
    final covering = AnimationController(vsync: tester);
    addTearDown(incoming.dispose);
    addTearDown(covering.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Stack(
          children: [
            PageFade(
              animation: const AlwaysStoppedAnimation(1),
              secondaryAnimation: covering,
              child: const Text('old page'),
            ),
            PageFade(
              animation: incoming,
              secondaryAnimation: const AlwaysStoppedAnimation(0),
              child: const Text('new page'),
            ),
          ],
        ),
      ),
    );

    double opacityOf(String text) {
      return tester
          .widget<Opacity>(
            find
                .ancestor(of: find.text(text), matching: find.byType(Opacity))
                .first,
          )
          .opacity;
    }

    incoming.value = 0.2;
    covering.value = 0.2;
    await tester.pump();
    expect(opacityOf('old page'), greaterThan(0));
    expect(opacityOf('new page'), 0);

    incoming.value = 0.35;
    covering.value = 0.35;
    await tester.pump();
    expect(opacityOf('old page'), 0);
    expect(opacityOf('new page'), 0);

    incoming.value = 0.6;
    covering.value = 0.6;
    await tester.pump();
    expect(opacityOf('old page'), 0);
    expect(opacityOf('new page'), greaterThan(0));
  });
}

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Ждёт, пока движение снимет страницу и сделает первый кадр.
Future<void> _motionStarts(WidgetTester tester) async {
  final frame =
      tester.state<PageMotionFrameState>(find.byType(PageMotionFrame));
  for (var i = 0; i < 8 && !frame.isMoving; i++) {
    await tester.pump();
  }
  expect(frame.isMoving, isTrue);
  // Кадр новой страницы и кадр, с которого движение начинает отсчёт.
  await tester.pump();
  await tester.pump();
}

/// Что на самом деле нарисовано на экране.
Future<Color Function(int x, int y)> _pixels(
  WidgetTester tester,
  GlobalKey scene,
) async {
  final boundary =
      tester.renderObject<RenderRepaintBoundary>(find.byKey(scene));
  final (width, bytes) = (await tester.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = await image.toByteData();
    final width = image.width;
    image.dispose();
    return (width, bytes!);
  }))!;
  return (int x, int y) {
    final at = (y * width + x) * 4;
    return Color.fromARGB(
      bytes.getUint8(at + 3),
      bytes.getUint8(at),
      bytes.getUint8(at + 1),
      bytes.getUint8(at + 2),
    );
  };
}
