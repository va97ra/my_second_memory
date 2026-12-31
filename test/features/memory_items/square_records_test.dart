import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/app/app.dart';
import 'package:ezhednevnik_v2/src/features/memory_items/memory_items.dart';
import 'package:ezhednevnik_v2/src/features/recurrence/recurrence.dart';
import 'package:ezhednevnik_v2/src/features/security/security.dart';
import 'package:ezhednevnik_v2/src/navigation/app_router.dart';
import 'package:ezhednevnik_v2/src/shared/ui/memory_card/memory_fitted_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import '../../support/widget_test_harness.dart';

void main() {
  useTestEnvironment();
  final day = DateTime(2026, 12, 26);
  final dayUrl = '/calendar/day?date=${DateFormat('yyyy-MM-dd').format(day)}';
  Finder key(String k) => find.byKey(ValueKey(k));
  Finder card(String id) => key('memory_sticker_$id');

  MemoryItem record(String id, {bool archived = false, bool note = false}) =>
      MemoryItem(
        id: id,
        type: MemoryType.note,
        title: 'Поверка счётчика $id',
        body: 'Поверка счётчика $id, оплата за декабрь #коммуналка',
        isUndated: note,
        memoryDate: day,
        status: archived ? MemoryStatus.archived : MemoryStatus.active,
        createdAt: day,
        updatedAt: day,
      );

  Future<EmptyMemoryRepository> open(WidgetTester tester, double width,
      {double scale = 1, double height = 820, bool archive = false}) async {
    await tester.binding.setSurfaceSize(Size(width, height));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final repo = EmptyMemoryRepository()
      ..savedItems = [
        for (var i = 0; i < 7; i++)
          record('r$i', archived: archive, note: archive && i == 0),
      ];
    await tester.pumpWidget(testProviderScope(
      overrides: [
        memoryRepositoryProvider.overrideWithValue(repo),
        securityServiceProvider.overrideWithValue(UnlockedSecurityService()),
      ],
      child: const EzhednevnikV2App(),
    ));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(EzhednevnikV2App)),
    );
    container.read(appRouterProvider).go(archive ? '/memory' : dayUrl);
    await tester.pumpAndSettle();
    return repo;
  }

  void checkRow(WidgetTester tester) {
    final tiles = find.byType(MemorySticker).hitTestable().evaluate().toList();
    expect(tiles.length, greaterThanOrEqualTo(3));
    final first = tester.getRect(find.byWidget(tiles.first.widget));
    for (final element in tiles.take(3)) {
      final tile = element.widget as MemorySticker;
      final rect = tester.getRect(card(tile.itemId));
      expect(rect.width, closeTo(rect.height, 0.5));
      expect(rect.top, closeTo(first.top, 1));
      final strip = tester.getRect(key('memory_sticker_strip_${tile.itemId}'));
      expect(strip.top, closeTo(rect.top, 1));
      expect(strip.width, closeTo(rect.width, 2));
    }
    expect(tester.takeException(), isNull);
  }

  for (final (width, scale) in [
    (320.0, 2.0),
    (360.0, 1.0),
    (600.0, 1.3),
    (840.0, 1.3)
  ]) {
    for (final archive in [false, true]) {
      testWidgets(
          '${archive ? "Архив" : "День"} · квадратные записи $width × $scale',
          (tester) async {
        await open(tester, width, scale: scale, archive: archive);
        checkRow(tester);
      });
    }
  }

  testWidgets('Запись без времени можно завершить и убрать из дня в архив',
      (tester) async {
    final repo = await open(tester, 360);
    final id =
        tester.widget<MemorySticker>(find.byType(MemorySticker).first).itemId;
    MemoryItem current() => repo.savedItems.singleWhere((v) => v.id == id);
    await tester.tap(key('memory_sticker_done_$id'));
    await tester.pumpAndSettle();
    expect(current().isDone, isTrue);
    await tester.longPress(card(id));
    await tester.pumpAndSettle();
    await tester.tap(key('sticker_archive_$id'));
    await tester.pumpAndSettle();
    expect(current().isArchived, isTrue);
    expect(card(id), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('С клавиатуры открывается именно выбранная запись',
      (tester) async {
    await open(tester, 360);
    final id =
        tester.widget<MemorySticker>(find.byType(MemorySticker).first).itemId;
    final body =
        find.descendant(of: card(id), matching: find.byType(MemoryFittedText));
    final scope = Focus.of(tester.element(body));
    scope.requestFocus();
    await tester.pump();
    expect(scope.hasPrimaryFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(milliseconds: 220));
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<MemoryItemDetailScreen>(find.byType(MemoryItemDetailScreen))
            .itemId,
        id);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Архив возвращает только выбранный повтор, без второй строки',
      (tester) async {
    final repo = await open(tester, 360, archive: true);
    final container = ProviderScope.containerOf(
        tester.element(find.byType(EzhednevnikV2App)));
    final series = container.read(recurrenceSeriesControllerProvider.notifier);
    final origin =
        record('bill').copyWith(type: MemoryType.payment, amountMinor: 42650);
    await container.read(memoryItemsControllerProvider.notifier).add(origin);
    final recurring =
        await series.setFrequency(origin, RecurrenceFrequency.monthly);
    final first = occurrenceFromSeries(recurring, DateTime(2027, 1, 26));
    final second = occurrenceFromSeries(recurring, DateTime(2027, 2, 26));
    await series.archiveOccurrence(first);
    await series.archiveOccurrence(second);
    await tester.pumpAndSettle();
    expect(card(first.id), findsOneWidget);
    expect(card(second.id), findsOneWidget);
    expect(find.text('426,50\u00a0₽'), findsNWidgets(2));
    await tester.tap(key('memory_sticker_restore_${first.id}'));
    await tester.pumpAndSettle();
    expect(card(first.id), findsNothing);
    expect(card(second.id), findsOneWidget);
    expect(
        container.read(memoryItemsForDayProvider(first.memoryDate)).single.id,
        first.id);
    expect(
        container.read(memoryItemsForDayProvider(second.memoryDate)), isEmpty);
    final calendar = container.read(calendarItemsForRangeProvider(
      RecurrenceRange(first.memoryDate, second.memoryDate),
    ));
    expect(calendar.map((v) => v.id), [first.id]);
    expect(
        container.read(memoryItemByIdProvider(second.id))?.isArchived, isTrue);
    expect(repo.savedItems.where((v) => v.seriesId != null), isEmpty);
    expect(repo.savedItems, hasLength(7));
    expect(tester.takeException(), isNull);
  });

  testWidgets('В архиве восстановление вместо галочки и повторной архивации',
      (tester) async {
    final repo = await open(tester, 360, archive: true);
    for (final id in ['r0', 'r1']) {
      expect(key('memory_sticker_done_$id'), findsNothing);
      final restore = key('memory_sticker_restore_$id');
      expect(restore, findsOneWidget);
      expect(tester.getSize(restore).shortestSide, greaterThanOrEqualTo(44));
      if (id == 'r0') {
        await tester.longPress(card(id));
        await tester.pumpAndSettle();
        expect(key('sticker_archive_$id'), findsNothing);
        expect(key('sticker_restore_$id'), findsOneWidget);
        await tester.tap(key('sticker_restore_$id'));
      } else {
        await tester.tap(restore);
      }
      await tester.pumpAndSettle();
      expect(card(id), findsNothing);
      final saved = repo.savedItems.singleWhere((v) => v.id == id);
      expect(saved.isArchived, isFalse);
      expect(saved.isUndated, id == 'r0');
    }
    expect(repo.savedItems, hasLength(7));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Закрытие меню не открывает редактор и не меняет запись',
      (tester) async {
    final repo = await open(tester, 360, archive: true);
    await tester.longPress(card('r0'));
    await tester.pumpAndSettle();
    expect(key('sticker_restore_r0'), findsOneWidget);
    await tester.tapAt(const Offset(95, 180));
    await tester.pumpAndSettle();
    expect(key('sticker_restore_r0'), findsNothing);
    expect(repo.savedItems.every((item) => item.isArchived), isTrue);
    expect(card('r0'), findsOneWidget);
    expect(key('memory_sticker_restore_r0'), findsOneWidget);
  });
}
