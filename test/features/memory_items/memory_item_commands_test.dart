import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/memory_items/state/memory_item_commands.dart';
import 'package:ezhednevnik_v2/src/features/memory_items/state/memory_items_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/memory_items_test_support.dart';
import '../../support/widget_test_harness.dart';

void main() {
  useTestEnvironment();

  testWidgets('moveMemoryToDay updates updatedAt on plain records',
      (tester) async {
    final oldTime = DateTime(2025, 1, 1);
    final item = MemoryItem(
      id: 'plain',
      type: MemoryType.task,
      title: 'Задача',
      memoryDate: DateTime(2026, 5, 10),
      createdAt: oldTime,
      updatedAt: oldTime,
    );
    final repo = FakeMemoryRepository([item]);
    late WidgetRef capturedRef;
    await tester.pumpWidget(
      testProviderScope(
        overrides: [memoryRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) {
              capturedRef = ref;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await moveMemoryToDay(capturedRef, item, DateTime(2026, 5, 12));

    expect(repo.items.single.memoryDate, DateTime(2026, 5, 12));
    expect(repo.items.single.updatedAt.isAfter(oldTime), isTrue);
  });

  testWidgets('dropMemoryOn updates updatedAt when reordering priorities',
      (tester) async {
    final oldTime = DateTime(2025, 1, 1);
    final day = DateTime(2026, 5, 10);
    final first = MemoryItem(
      id: 'first',
      type: MemoryType.task,
      title: 'Первая',
      memoryDate: day,
      createdAt: oldTime,
      updatedAt: oldTime,
      priority: 2,
    );
    final second = MemoryItem(
      id: 'second',
      type: MemoryType.task,
      title: 'Вторая',
      memoryDate: day,
      createdAt: oldTime.add(const Duration(minutes: 1)),
      updatedAt: oldTime,
      priority: 1,
    );
    final repo = FakeMemoryRepository([first, second]);
    late WidgetRef capturedRef;
    await tester.pumpWidget(
      testProviderScope(
        overrides: [memoryRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) {
              capturedRef = ref;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await capturedRef.read(memoryItemsLoadProvider.future);

    await dropMemoryOn(capturedRef, second, first);

    final updatedSecond = repo.items.firstWhere((i) => i.id == 'second');
    expect(updatedSecond.priority, 2);
    expect(updatedSecond.updatedAt.isAfter(oldTime), isTrue);
  });
}
