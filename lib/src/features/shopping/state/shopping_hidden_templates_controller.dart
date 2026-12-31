import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_diary_operations.dart';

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

  @override
  List<ShoppingHiddenTemplate> build() {
    _repository = ref.watch(shoppingHiddenTemplateRepositoryProvider);
    _sync = ref.watch(syncMutationObserverProvider);
    _loadFuture = _load(ref);
    return const [];
  }

  Future<void> load() => _loadFuture;

  Future<void> _load(Ref source) async {
    final templates = await _repository.loadHidden();
    if (source.mounted) state = templates;
  }

  /// Убирает заготовку [name] из разделов на всех устройствах.
  Future<void> hide(String name) async {
    await ref.inSameDiary(_loadFuture);
    final hidden =
        ShoppingHiddenTemplate(name: name, updatedAt: DateTime.now());
    await _persist(
        () => [
              for (final template in state)
                if (template.id != hidden.id) template,
              hidden,
            ],
        notify: true);
  }

  /// Возвращает заготовку: её снова вписали руками.
  Future<void> unhide(String name) async {
    await ref.inSameDiary(_loadFuture);
    final key = shoppingNameKey(name);
    if (!state.any((template) => template.id == key)) return;
    final deletedAt = DateTime.now();
    await ref.inSameDiary(_sync.shoppingHiddenTemplateDeleted(key, deletedAt));
    await _persist(() => [
          for (final template in state)
            if (template.id != key) template,
        ]);
  }

  Future<void> replaceAll(List<ShoppingHiddenTemplate> templates) async {
    await ref.inSameDiary(_loadFuture);
    await _persist(() => templates);
  }

  Future<void> replaceAllFromSync(
    List<ShoppingHiddenTemplate> templates, {
    required List<ShoppingHiddenTemplate> baseline,
  }) async {
    await ref.inSameDiary(_loadFuture);
    await _persist(() => mergeSyncedEntities(
          incoming: templates,
          current: state,
          baseline: baseline,
          idOf: (template) => template.id,
          updatedAtOf: (template) => template.updatedAt,
        ));
  }

  Future<void> _persist(List<ShoppingHiddenTemplate> Function() change,
          {bool notify = false}) =>
      ref.commitDiary<List<ShoppingHiddenTemplate>>(
        change: change,
        save: _repository.saveHidden,
        reload: _repository.loadHidden,
        publish: (saved) => state = saved,
        onSaved: notify ? _sync.shoppingHiddenTemplatesChanged : null,
      );
}
