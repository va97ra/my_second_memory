import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/app/app.dart';
import 'package:ezhednevnik_v2/src/features/memory_items/memory_items.dart';
import 'package:ezhednevnik_v2/src/features/security/security.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import '../../support/widget_test_harness.dart';

void main() {
  useTestEnvironment();

  for (final (fail, rejectCopies) in [
    (false, false),
    (true, false),
    (false, true)
  ]) {
    testWidgets(
        fail
            ? 'При отказе записи дублирование не копирует старый текст'
            : rejectCopies
                ? 'Отказ копирования сохраняет выбор и позволяет повторить'
                : 'Дублирование до автосохранения берёт последнюю правку',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final now = DateTime.now();
      final day = DateTime(now.year, now.month, 12);
      final dayKey = DateFormat('yyyy-MM-dd').format(day);
      final repo = _Repository()
        ..savedItems = [
          MemoryItem(
            id: 'original',
            type: MemoryType.note,
            title: 'Билеты',
            body: 'Билеты',
            memoryDate: day,
            createdAt: now,
            updatedAt: now,
          ),
        ];
      await tester.pumpWidget(testProviderScope(
        overrides: [
          memoryRepositoryProvider.overrideWithValue(repo),
          securityServiceProvider.overrideWithValue(UnlockedSecurityService()),
        ],
        child: const EzhednevnikV2App(),
      ));
      await tester.pumpAndSettle();
      await openTab(tester, 'calendar');
      Future<void> tap(Finder target) async {
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tap(find.byKey(ValueKey('calendar_day_$dayKey')));
      await tap(find.text('Билеты').first);
      repo.reject = fail;
      await tester.enterText(
          find.byKey(const ValueKey('record_editor_text')), 'Билеты на поезд');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('memory_editor_menu')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(repo.savedItems.single.plainBody, 'Билеты');
      await tap(find.text('Дублировать на даты'));
      if (fail) {
        expect(find.text('Ошибка сохранения'), findsOneWidget);
        expect(find.text('Создать копии (0)'), findsNothing);
        expect(repo.savedItems.single.plainBody, 'Билеты');
        expect(find.text('Билеты на поезд'), findsOneWidget);
        return;
      }
      await tap(find.text('13').last);
      if (rejectCopies) {
        repo.reject = true;
        await tap(find.text('Создать копии (1)'));
        expect(tester.takeException(), isNull);
        expect(repo.savedItems, hasLength(1));
        expect(find.text('Не удалось сохранить копии. Попробуйте ещё раз.'),
            findsOneWidget);
        expect(find.text('Создать копии (1)'), findsOneWidget);
        repo.reject = false;
      }
      await tap(find.text('Создать копии (1)'));
      expect(repo.savedItems, hasLength(2));
      final copy = repo.savedItems.singleWhere((item) => item.id != 'original');
      expect(copy.memoryDate, DateTime(day.year, day.month, 13));
      expect(copy.plainBody, 'Билеты на поезд');
      expect(tester.takeException(), isNull);
    });
  }
}

class _Repository extends EmptyMemoryRepository {
  bool reject = false;
  @override
  Future<void> upsert(MemoryItem item) async {
    if (reject) throw StateError('disk full');
    await super.upsert(item);
  }
}
