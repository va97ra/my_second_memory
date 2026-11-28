import 'package:ez_core/ez_core.dart';
import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_storage_scope_provider.dart';
import '../../security/security.dart';
import '../../sync/sync.dart';

final shoppingHiddenTemplateRepositoryProvider =
    Provider<ShoppingHiddenTemplateRepository>((ref) {
  final session = ref.watch(securitySessionProvider);
  final cipher = session.cipher;
  const plainRepository = LocalShoppingHiddenTemplateRepository();
  if (session.hasPin && cipher != null) {
    return EncryptedShoppingHiddenTemplateRepository(
      store: EncryptedJsonStore(cipher: cipher),
      plainRepository: plainRepository,
      backend: ref.watch(localStorageScopeProvider).secureEntityBackend,
    );
  }
  return plainRepository;
});

final shoppingHiddenTemplatesControllerProvider = NotifierProvider<
    ShoppingHiddenTemplatesController, List<ShoppingHiddenTemplate>>(
  ShoppingHiddenTemplatesController.new,
);

/// Ключи убранных заготовок: по ним разделы и подсказки их не показывают.
final shoppingHiddenTemplateKeysProvider = Provider<Set<String>>((ref) {
  return {
    for (final template in ref.watch(shoppingHiddenTemplatesControllerProvider))
      template.id,
  };
});

/// Убранные из разделов заготовки.
class ShoppingHiddenTemplatesController
    extends Notifier<List<ShoppingHiddenTemplate>> {
  late ShoppingHiddenTemplateRepository _repository;
  late SyncMutationObserver _sync;
  late Future<void> _loadFuture;
  final _writes = SequentialTaskQueue();

  @override
  List<ShoppingHiddenTemplate> build() {
    _repository = ref.watch(shoppingHiddenTemplateRepositoryProvider);
    _sync = ref.watch(syncMutationObserverProvider);
    _loadFuture = _load();
    return const [];
  }

  Future<void> load() => _loadFuture;

  Future<void> _load() async {
    final templates = await _repository.loadHidden();
    if (ref.mounted) state = templates;
  }

  /// Убирает заготовку [name] из разделов на всех устройствах.
  Future<void> hide(String name) async {
    await _loadFuture;
    final hidden =
        ShoppingHiddenTemplate(name: name, updatedAt: DateTime.now());
    state = [
      for (final template in state)
        if (template.id != hidden.id) template,
      hidden,
    ];
    await _persist();
    _sync.shoppingHiddenTemplatesChanged();
  }

  /// Возвращает заготовку: её снова вписали руками.
  Future<void> unhide(String name) async {
    await _loadFuture;
    final key = shoppingNameKey(name);
    if (!state.any((template) => template.id == key)) return;
    final deletedAt = DateTime.now();
    await _sync.shoppingHiddenTemplateDeleted(key, deletedAt);
    state = [
      for (final template in state)
        if (template.id != key) template,
    ];
    await _persist();
  }

  Future<void> replaceAll(List<ShoppingHiddenTemplate> templates) async {
    await _loadFuture;
    state = templates;
    await _persist();
  }

  Future<void> replaceAllFromSync(
    List<ShoppingHiddenTemplate> templates, {
    required List<ShoppingHiddenTemplate> baseline,
  }) async {
    await _loadFuture;
    state = mergeSyncedEntities(
      incoming: templates,
      current: state,
      baseline: baseline,
      idOf: (template) => template.id,
      updatedAtOf: (template) => template.updatedAt,
    );
    await _persist();
  }

  Future<void> _persist() {
    final snapshot = state;
    return _writes.add(() => _repository.saveHidden(snapshot));
  }
}
