import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/app/app.dart';
import 'package:ezhednevnik_v2/src/app/feel/channel_press_feedback.dart';
import 'package:ezhednevnik_v2/src/features/memory_items/state/memory_items_controller.dart';
import 'package:ezhednevnik_v2/src/features/security/security.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/widget_test_harness.dart';

void main() {
  useTestEnvironment();

  final heard = <String>[];
  setUp(() {
    heard.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ChannelPressFeedback.channel, (call) async {
      if (call.method == 'play') {
        heard.add((call.arguments as Map)['asset'] as String);
      }
      return null;
    });
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ChannelPressFeedback.channel, null),
  );
  bool struck() => heard.any((asset) => asset.contains('/seal_'));

  Finder card(String id) => find.byKey(ValueKey('memory_sticker_$id'));
  Finder box(String id) => find.byKey(ValueKey('memory_sticker_done_$id'));
  final print = find.descendant(
    of: card('a'),
    matching: find.byType(SealPrint),
  );

  Future<EmptyMemoryRepository> open(
    WidgetTester tester, {
    double width = 360,
    EmptyMemoryRepository? storage,
  }) async {
    await tester.binding.setSurfaceSize(Size(width, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final now = DateTime.now();
    final repository = (storage ?? EmptyMemoryRepository())
      ..savedItems = [
        for (final id in ['a', 'b'])
          MemoryItem(
            id: id,
            type: MemoryType.note,
            title: 'Записка $id',
            body: 'Записка $id',
            memoryDate: now,
            isUndated: true,
            createdAt: now,
            updatedAt: now,
          ),
      ];
    await tester.pumpWidget(
      testProviderScope(
        overrides: [
          memoryRepositoryProvider.overrideWithValue(repository),
          securityServiceProvider.overrideWithValue(UnlockedSecurityService()),
        ],
        child: const EzhednevnikV2App(),
      ),
    );
    await tester.pumpAndSettle();
    await openTab(tester, 'notes');
    return repository;
  }

  MemoryStatus statusOf(EmptyMemoryRepository repository) =>
      repository.savedItems.firstWhere((item) => item.id == 'a').status;

  testWidgets('При отказе хранилища печать не остаётся, видна ошибка',
      (tester) async {
    final repo = _Refusing();
    await open(tester, storage: repo);
    await tester.tap(box('a'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(statusOf(repo), MemoryStatus.active);
    expect(print, findsNothing);
    expect(find.byType(SealFlight), findsNothing);
    expect(struck(), isFalse);
    expect(find.text('Ошибка сохранения'), findsOneWidget);
    repo.reject = false;
    await tester.tap(box('a'));
    await tester.pumpAndSettle();
    expect(statusOf(repo), MemoryStatus.done);
    expect(print, findsOneWidget);
  });

  for (final width in [320.0, 360.0]) {
    testWidgets('печать прилетает, ударяет и оставляет оттиск ($width)',
        (tester) async {
      final repository = await open(tester, width: width);
      final place = tester.getRect(card('a'));

      await tester.tap(box('a'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      // Дело уже сохранено, но печать ещё в воздухе, а листок ждёт на месте.
      expect(statusOf(repository), MemoryStatus.done);
      expect(find.byType(SealFlight), findsOneWidget);
      expect(print, findsNothing);
      expect(struck(), isFalse);

      await tester.pump(const Duration(milliseconds: 200));
      expect(print, findsOneWidget);
      expect(struck(), isTrue);
      expect(find.text('Выполненные'), findsNothing);

      await tester.pumpAndSettle();
      expect(find.byType(SealFlight), findsNothing);
      expect(print, findsOneWidget);
      expect(tester.getRect(card('a')).top, greaterThan(place.top));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('галочку сняли, пока печать летит: оттиска нет', (tester) async {
    final repository = await open(tester);
    await tester.tap(box('a'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    await tester.tap(box('a'));
    await tester.pumpAndSettle();

    expect(statusOf(repository), MemoryStatus.active);
    expect(find.byType(SealFlight), findsNothing);
    expect(print, findsNothing);
    expect(struck(), isFalse);

    // И ставится заново.
    await tester.tap(box('a'));
    await tester.pumpAndSettle();
    expect(print, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ушли с вкладки, пока печать летит', (tester) async {
    await open(tester);
    await tester.tap(box('a'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    await openTab(tester, 'calendar');
    await openTab(tester, 'notes');

    expect(find.byType(SealFlight), findsNothing);
    expect(print, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('без анимаций оттиск стоит сразу', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await open(tester);
    await tester.tap(box('a'));
    await tester.pump();

    expect(find.byType(SealFlight), findsNothing);
    expect(print, findsOneWidget);
    expect(struck(), isTrue);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

class _Refusing extends EmptyMemoryRepository {
  bool reject = true;
  @override
  Future<void> upsert(MemoryItem item) async {
    if (reject) throw StateError('write failed');
    return super.upsert(item);
  }
}
