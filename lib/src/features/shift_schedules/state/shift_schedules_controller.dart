import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_diary_operations.dart';

import 'package:ez_data/ez_data.dart';
import '../../security/security.dart';
import 'package:ez_domain/ez_domain.dart';
import '../../sync/sync.dart';
import '../../../app/local_storage_scope_provider.dart';
import '../../../shared/state/notification_providers.dart';

final shiftScheduleRepositoryProvider =
    Provider<ShiftScheduleRepository>((ref) {
  const plainRepository = LocalShiftScheduleRepository();
  final session = ref.watch(securitySessionProvider);
  final cipher = session.cipher;
  if (session.hasPin && cipher != null) {
    return EncryptedShiftScheduleRepository(
      store: EncryptedJsonStore(cipher: cipher),
      plainRepository: plainRepository,
      backend: ref.watch(localStorageScopeProvider).secureEntityBackend,
    );
  }
  return plainRepository;
});

/// Один график по идентификатору.
final shiftScheduleByIdProvider =
    Provider.family<ShiftSchedule?, String>((ref, id) {
  return ref.watch(
    shiftSchedulesControllerProvider.select((schedules) {
      for (final schedule in schedules) {
        if (schedule.id == id) return schedule;
      }
      return null;
    }),
  );
});

final shiftSchedulesControllerProvider =
    NotifierProvider<ShiftSchedulesController, List<ShiftSchedule>>(
  ShiftSchedulesController.new,
);

final shiftSchedulesLoadProvider = FutureProvider<void>((ref) {
  ref.watch(shiftScheduleRepositoryProvider);
  return ref.watch(shiftSchedulesControllerProvider.notifier).load();
});

class ShiftSchedulesController extends Notifier<List<ShiftSchedule>> {
  late ShiftScheduleRepository _repository;
  late ShiftAlarmScheduler _alarms;
  late SyncMutationObserver _sync;
  late Future<void> _loadFuture;

  @override
  List<ShiftSchedule> build() {
    _repository = ref.watch(shiftScheduleRepositoryProvider);
    _alarms = ref.watch(shiftAlarmSchedulerProvider);
    _sync = ref.watch(syncMutationObserverProvider);
    _loadFuture = _load(ref);
    return const [];
  }

  Future<void> load() => _loadFuture;

  Future<void> _load(Ref source) async {
    final storedSchedules = await _repository.loadSchedules();
    if (!source.mounted) return;
    final now = DateTime.now();
    final needsTimestampMigration =
        storedSchedules.any((schedule) => schedule.updatedAt == null);
    final migratedSchedules = [
      for (final schedule in storedSchedules)
        if (schedule.updatedAt == null)
          schedule.copyWith(updatedAt: now)
        else
          schedule,
    ];
    final deduplication = deduplicateShiftSchedules(migratedSchedules);
    final schedules = deduplication.schedules;
    if (needsTimestampMigration || deduplication.duplicateIds.isNotEmpty) {
      await source.writeDiary(() => _repository.saveSchedules(schedules));
    }
    if (!source.mounted) return;
    state = _sort(schedules);
    unawaited(_safeReconcileAlarms());
  }

  Future<void> add(ShiftSchedule schedule) async {
    await ref.inSameDiary(_loadFuture);
    await _persist(
        () => _sort(deduplicateShiftSchedules([
              ...state,
              schedule.copyWith(updatedAt: DateTime.now()),
            ]).schedules),
        notify: true);
    await _safeReconcileAlarms(force: true);
  }

  Future<void> update(ShiftSchedule schedule) async {
    await ref.inSameDiary(_loadFuture);
    final updated = schedule.copyWith(updatedAt: DateTime.now());
    await _persist(
        () => _sort(deduplicateShiftSchedules([
              for (final existing in state)
                if (existing.id == schedule.id) updated else existing,
            ]).schedules),
        notify: true);
    await _safeReconcileAlarms(force: true);
  }

  Future<void> toggleEnabled(String id) async {
    await ref.inSameDiary(_loadFuture);
    final now = DateTime.now();
    await _persist(
        () => _sort(deduplicateShiftSchedules([
              for (final schedule in state)
                if (schedule.id == id)
                  schedule.copyWith(
                    isEnabled: !schedule.isEnabled,
                    updatedAt: now,
                  )
                else
                  schedule,
            ]).schedules),
        notify: true);
    await _safeReconcileAlarms(force: true);
  }

  Future<void> delete(String id) async {
    await ref.inSameDiary(_loadFuture);
    final deletedAt = DateTime.now();
    await ref.inSameDiary(_sync.shiftScheduleDeleted(id, deletedAt));
    await _persist(() => [
          for (final schedule in state)
            if (schedule.id != id) schedule,
        ]);
    await _safeReconcileAlarms(force: true);
  }

  Future<void> _persist(List<ShiftSchedule> Function() change,
          {bool notify = false}) =>
      ref.commitDiary<List<ShiftSchedule>>(
        change: change,
        save: _repository.saveSchedules,
        reload: () async => _sort(await _repository.loadSchedules()),
        publish: (saved) => state = saved,
        onSaved: notify ? _sync.shiftSchedulesChanged : null,
      );

  Future<void> replaceAll(List<ShiftSchedule> schedules) async {
    await ref.inSameDiary(_loadFuture);
    await _persist(() => _sort(deduplicateShiftSchedules(schedules).schedules));
    await _safeReconcileAlarms(force: true);
  }

  List<ShiftSchedule> workingOn(DateTime date) {
    return [
      for (final schedule in state)
        if (schedule.isWorkday(date)) schedule,
    ];
  }

  Future<void> replaceAllFromSync(
    List<ShiftSchedule> schedules, {
    required List<ShiftSchedule> baseline,
  }) async {
    await ref.inSameDiary(_loadFuture);
    await _persist(() {
      final merged = mergeSyncedEntities(
        incoming: schedules,
        current: state,
        baseline: baseline,
        idOf: (schedule) => schedule.id,
        updatedAtOf: (schedule) => schedule.syncUpdatedAt,
      );
      return _sort(deduplicateShiftSchedules(merged).schedules);
    });
    await _safeReconcileAlarms(force: true);
  }

  Future<void> _safeReconcileAlarms({bool force = false}) async {
    try {
      await _alarms.reconcileShiftAlarms(state, force: force);
    } catch (_) {
      // The schedule remains saved if Android rejects an exact alarm.
    }
  }

  List<ShiftSchedule> _sort(List<ShiftSchedule> schedules) {
    return [...schedules]..sort((a, b) {
        final byName = a.organizationName.compareTo(b.organizationName);
        if (byName != 0) {
          return byName;
        }
        return a.startDate.compareTo(b.startDate);
      });
  }
}
