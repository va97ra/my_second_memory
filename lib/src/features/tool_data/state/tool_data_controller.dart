import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_diary_operations.dart';

import '../../../app/local_storage_scope_provider.dart';
import '../../security/security.dart';
import '../../sync/sync.dart';

final toolDataRepositoryProvider = Provider<ToolDataRepository>((ref) {
  final session = ref.watch(securitySessionProvider);
  final storage = ref.watch(localStorageScopeProvider);
  final plainRepository = storage.toolDataRepository;
  if (session.hasPin && session.cipher != null) {
    return EncryptedToolDataRepository(
      store: EncryptedJsonStore(cipher: session.cipher!),
      plainRepository: plainRepository,
      backend: storage.secureEntityBackend,
    );
  }
  return plainRepository;
});

final toolDataControllerProvider =
    NotifierProvider<ToolDataController, AsyncValue<ToolDataSnapshot>>(
  ToolDataController.new,
);

class ToolDataController extends Notifier<AsyncValue<ToolDataSnapshot>> {
  late ToolDataRepository _repository;
  late SyncMutationObserver _sync;
  late Future<void> _loadFuture;

  @override
  AsyncValue<ToolDataSnapshot> build() {
    _repository = ref.watch(toolDataRepositoryProvider);
    _sync = ref.watch(syncMutationObserverProvider);
    _loadFuture = _load(ref);
    return const AsyncValue.loading();
  }

  Future<void> load() async {
    await ref.inSameDiary(_loadFuture);
    if (state.hasError) {
      Error.throwWithStackTrace(state.error!, state.stackTrace!);
    }
  }

  ToolDataSnapshot get snapshot => state.requireValue;

  Future<void> _load(Ref source) async {
    final result = await AsyncValue.guard(_repository.load);
    if (source.mounted) state = result;
  }

  Future<void> saveCalculation(SavedToolCalculation calculation) =>
      _save((current) => [
            calculation,
            for (final item in current)
              if (item.id != calculation.id) item,
          ]);

  Future<void> deleteCalculation(String id) async {
    await ref.inSameDiary(load());
    await ref.inSameDiary(_sync.toolCalculationDeleted(id, DateTime.now()));
    await _save(
        (current) => [
              for (final item in current)
                if (item.id != id) item,
            ],
        notify: false);
  }

  Future<void> renameCalculation(String id, String name) => _save((current) => [
        for (final item in current)
          if (item.id == id)
            item.copyWith(name: name.trim(), updatedAt: DateTime.now())
          else
            item,
      ]);

  Future<void> replaceCalculationsFromSync(
    List<SavedToolCalculation> calculations, {
    required List<SavedToolCalculation> baseline,
  }) =>
      _save(
          (current) => _newestFirst(
                mergeSyncedEntities(
                  incoming: calculations,
                  current: current,
                  baseline: baseline,
                  idOf: (item) => item.id,
                  updatedAtOf: (item) => item.updatedAt,
                ),
                (item) => item.updatedAt,
              ),
          notify: false);

  Future<void> _save(
      List<SavedToolCalculation> Function(List<SavedToolCalculation>) change,
      {bool notify = true}) async {
    await ref.inSameDiary(load());
    await ref.commitDiary<ToolDataSnapshot>(
      change: () =>
          ToolDataSnapshot(calculations: change(snapshot.calculations)),
      save: _repository.replaceAll,
      reload: _repository.load,
      publish: (saved) => state = AsyncValue.data(saved),
      onSaved: notify ? _sync.toolCalculationsChanged : null,
    );
  }
}

/// Списки инструментов показываются свежим сверху. Ручная правка кладёт новое
/// в начало сама; после слияния порядок восстанавливают по времени, иначе
/// приехавшее с другого устройства встаёт посреди списка.
List<T> _newestFirst<T>(List<T> items, DateTime Function(T) updatedAtOf) {
  final sorted = [
    ...items
  ]..sort((first, second) => updatedAtOf(second).compareTo(updatedAtOf(first)));
  return List<T>.unmodifiable(sorted);
}
