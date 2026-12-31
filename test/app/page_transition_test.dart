import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:ez_design/ez_design.dart';
import 'package:ezhednevnik_v2/src/app/app.dart';
import 'package:ezhednevnik_v2/src/features/memory_items/state/memory_items_controller.dart';
import 'package:ezhednevnik_v2/src/features/security/state/security_provider.dart';
import 'package:ezhednevnik_v2/src/features/shift_schedules/state/shift_schedules_controller.dart';
import 'package:ezhednevnik_v2/src/navigation/page_route.dart';
import 'package:ezhednevnik_v2/src/shared/ui/keycap_tile.dart';

import '../support/widget_test_harness.dart';

void main() {
  testWidgets('disposing a moving sheet completes the turn safely',
      (tester) async {
    final frameKey = GlobalKey<PageTurnFrameState>();
    await tester.pumpWidget(
      MaterialApp(
        home: PageTurnFrame(
          key: frameKey,
          child: const ColoredBox(color: Colors.brown),
        ),
      ),
    );
    await tester.pump();

    final turn = frameKey.currentState!.turn(
      direction: PageTurnDirection.forward,
      switchContent: () {},
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.byKey(const ValueKey('page_turn_sheet')), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());

    expect(
      await turn.timeout(const Duration(seconds: 1)),
      isFalse,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('backward turn unfolds the captured target page', (tester) async {
    final frameKey = GlobalKey<PageTurnFrameState>();
    late StateSetter setHostState;
    var page = 'current';

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            setHostState = setState;
            return PageTurnFrame(
              key: frameKey,
              child: ColoredBox(
                color: page == 'current' ? Colors.green : Colors.orange,
                child: Center(child: Text(page)),
              ),
            );
          },
        ),
      ),
    );
    await tester.pump();

    final turn = frameKey.currentState!.turn(
      direction: PageTurnDirection.backward,
      switchContent: () => setHostState(() => page = 'previous'),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));

    expect(find.byKey(const ValueKey('page_turn_sheet')), findsOneWidget);
    expect(find.text('previous'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(await turn, isTrue);
    expect(find.text('previous'), findsOneWidget);
  });

  testWidgets('disabled animations switch content immediately', (tester) async {
    final frameKey = GlobalKey<PageTurnFrameState>();
    var switched = false;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: PageTurnFrame(
            key: frameKey,
            child: const ColoredBox(color: Colors.white),
          ),
        ),
      ),
    );

    final started = await frameKey.currentState!.turn(
      direction: PageTurnDirection.forward,
      switchContent: () => switched = true,
    );
    expect(started, isTrue);
    expect(switched, isTrue);
    expect(find.byKey(const ValueKey('page_turn_sheet')), findsNothing);
  });

  for (final platform in [TargetPlatform.windows, TargetPlatform.android]) {
    testWidgets(
        '${platform.name} route swaps without showing both pages at once',
        (tester) async {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            pageBuilder: (context, state) => appPage(
              context: context,
              state: state,
              child: const Scaffold(body: Text('first page')),
            ),
          ),
          GoRoute(
            path: '/next',
            pageBuilder: (context, state) => appPage(
              context: context,
              state: state,
              child: const Scaffold(body: Text('next page')),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MaterialApp.router(
          theme: ThemeData(platform: platform),
          routerConfig: router,
        ),
      );
      await tester.pumpAndSettle();

      router.go('/next');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));

      // Обёртка у страницы одна на всю жизнь, меняется её прозрачность.
      final transition = tester.widget<Opacity>(
        find
            .ancestor(
              of: find.text('next page'),
              matching: find.byKey(const ValueKey('app_route_transition')),
            )
            .first,
      );
      // Приходящая страница держится невидимой, пока уходит предыдущая:
      // пока обе видны разом, сквозь шкалу дня проступает календарь под ней.
      expect(transition.opacity, 0);

      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('next page'), findsOneWidget);
      expect(find.text('first page'), findsNothing);
    });
  }
  // На стеклянной теме страница прозрачная. Навигатор снимает заменённую
  // страницу только после того, как доиграет приход новой, и всё это время
  // она видна сквозь новую: на входе в день под шкалой проступал календарь,
  // на выходе шкала висела поверх календаря.
  testWidgets('a pushed page keeps its state when a menu opens over it',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      testProviderScope(
        overrides: [
          securityServiceProvider.overrideWithValue(UnlockedSecurityService()),
          memoryRepositoryProvider.overrideWithValue(FeedMemoryRepository()),
          shiftScheduleRepositoryProvider
              .overrideWithValue(FakeShiftScheduleRepository()),
        ],
        child: const EzhednevnikV2App(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Настройки'));
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(tester.element(find.text('Архив памяти')),
        alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Архив памяти'));
    await tester.pumpAndSettle();

    final filter = find.byKey(const ValueKey('feed_filter'));
    final before = tester.renderObject(filter);
    await tester.tap(filter);
    await tester.pumpAndSettle();

    // Страница под листом не пересобралась: тот же самый RenderBox кнопки.
    expect(identical(tester.renderObject(filter), before), isTrue);

    expect(find.widgetWithText(KeycapTile, 'Задача'), findsOneWidget);
  });
}
