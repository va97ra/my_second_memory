import 'dart:async';

import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/memory_items/memory_items.dart';
import 'package:ezhednevnik_v2/src/features/shift_schedules/shift_schedules.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/backup_test_support.dart' show memoryItem, shiftSchedule;
import '../../support/memory_items_test_support.dart';
import '../../support/provider_test_support.dart';
import '../../support/widget_test_harness.dart';

class _SlowNotes extends FakeMemoryRepository {
  _SlowNotes() : super([]);
  final pending = Completer<List<MemoryItem>>();
  @override
  Future<List<MemoryItem>> loadAll() => pending.future;
}

class _SlowShifts extends FakeShiftScheduleRepository {
  final pending = Completer<List<ShiftSchedule>>();
  @override
  Future<List<ShiftSchedule>> loadSchedules() => pending.future;
}

void main() {
  useTestEnvironment();
  final date = DateTime(2026, 12, 30);

  test('после смены хранилища ждём новые записи и игнорируем поздний ответ',
      () async {
    final first = _SlowNotes();
    final second = _SlowNotes();
    final source = testValueProvider<MemoryRepository>(first);
    final container = ProviderContainer.test(overrides: [
      memoryRepositoryProvider.overrideWith((ref) => ref.watch(source)),
    ]);
    final oldLoad =
        container.read(memoryItemsControllerProvider.notifier).load();
    container.read(source.notifier).set(second);
    final current =
        container.read(memoryItemsControllerProvider.notifier).load();
    second.pending.complete([memoryItem('new', date)]);
    await current;
    first.pending.complete([memoryItem('old', date)]);
    await oldLoad;
    expect(container.read(memoryItemsControllerProvider).single.id, 'new');
  });

  test('правка, начатая до загрузки, не переезжает в другой дневник', () async {
    final first = _SlowNotes();
    final current = FakeMemoryRepository([memoryItem('current', date)]);
    final source = testValueProvider<MemoryRepository>(first);
    final container = ProviderContainer.test(overrides: [
      memoryRepositoryProvider.overrideWith((ref) => ref.watch(source)),
    ]);
    final controller = container.read(memoryItemsControllerProvider.notifier);
    final pending = expectLater(
        controller.add(memoryItem('from-old-session', date)), throwsStateError);
    container.read(source.notifier).set(current);
    await container.read(memoryItemsLoadProvider.future);
    first.pending.complete([]);
    await pending;
    expect(current.items.map((item) => item.id), ['current']);
    expect(container.read(memoryItemsControllerProvider).single.id, 'current');
  });

  test('экран снова показывает загрузку после смены источника', () async {
    final source =
        testValueProvider<MemoryRepository>(FakeMemoryRepository([]));
    final container = ProviderContainer.test(overrides: [
      memoryRepositoryProvider.overrideWith((ref) => ref.watch(source)),
    ]);
    await container.read(memoryItemsLoadProvider.future);
    final delayed = _SlowNotes();
    container.read(source.notifier).set(delayed);
    expect(container.read(memoryItemsLoadProvider).isLoading, isTrue);
    delayed.pending.complete([memoryItem('new', date)]);
    await container.read(memoryItemsLoadProvider.future);
    expect(container.read(memoryItemsControllerProvider).single.id, 'new');
  });

  test('запоздалая миграция графика не перезаписывает восстановленный график',
      () async {
    final first = _SlowShifts();
    final current = shiftSchedule('new', date).copyWith(updatedAt: date);
    final second = FakeShiftScheduleRepository([current]);
    final source = testValueProvider<ShiftScheduleRepository>(first);
    final container = testContainer(overrides: [
      shiftScheduleRepositoryProvider.overrideWith((ref) => ref.watch(source)),
    ]);
    final earlier =
        container.read(shiftSchedulesControllerProvider.notifier).load();
    container.read(source.notifier).set(second);
    await container.read(shiftSchedulesControllerProvider.notifier).load();
    first.pending.complete([shiftSchedule('old', date)]);
    await earlier;
    expect(second.savedSchedules, isEmpty);
    expect(container.read(shiftSchedulesControllerProvider).single.id, 'new');
  });
}
