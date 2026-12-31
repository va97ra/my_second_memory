import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_diary_operations.dart';

import '../../../app/local_storage_scope_provider.dart';
import '../../security/security.dart';
import '../../shopping/shopping.dart';
import '../../sync/sync.dart';
import 'finance_month_ledger.dart';
import 'finance_preferences.dart';

final financeRepositoryProvider = Provider<FinanceRepository>((ref) {
  final session = ref.watch(securitySessionProvider);
  final storage = ref.watch(localStorageScopeProvider);
  final plainRepository = storage.financeRepository;
  if (session.hasPin && session.cipher != null) {
    return EncryptedFinanceRepository(
      store: EncryptedJsonStore(cipher: session.cipher!),
      plainRepository: plainRepository,
      backend: storage.secureEntityBackend,
    );
  }
  return plainRepository;
});

/// Идентификатор, под которым кассовый чек ложится в финансы. По нему же
/// чек узнаётся в закупке ([ShoppingReceipt.id]). Номера накопителя и
/// документа в него не попадают — только их свёртка.
Future<String> financeReceiptEntryId(FinanceReceipt receipt) async {
  final digest = await Sha256().hash(utf8.encode(receipt.fiscalKey));
  final key =
      digest.bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  return 'receipt_$key';
}

final financeControllerProvider =
    NotifierProvider<FinanceController, List<FinanceEntry>>(
  FinanceController.new,
);

/// Журнал прочитан из хранилища: до этого пустой список — ещё не ответ.
final financeEntriesLoadProvider = FutureProvider<void>((ref) {
  ref.watch(financeRepositoryProvider);
  return ref.watch(financeControllerProvider.notifier).load();
});

/// Одна операция по идентификатору: правка другой её карточку не трогает.
final financeEntryByIdProvider =
    Provider.family<FinanceEntry?, String>((ref, id) {
  return ref.watch(
    financeControllerProvider.select((entries) {
      for (final entry in entries) {
        if (entry.id == id) return entry;
      }
      return null;
    }),
  );
});

final financeMonthLedgerProvider = Provider<FinanceMonthLedger>((ref) {
  final currency = ref.watch(financeCurrencyProvider);
  final month = ref.watch(financeMonthProvider);
  final entries = ref.watch(financeControllerProvider);
  return FinanceMonthLedger.build(
    allEntries: entries,
    currencyCode: currency,
    month: month,
    today: DateTime.now(),
  );
});

class FinanceController extends Notifier<List<FinanceEntry>> {
  late FinanceRepository _repository;
  late SyncMutationObserver _sync;

  /// Записи в хранилище идут по одной и в том порядке, в каком сделаны
  /// правки: в хранилище уходит разница, и две правки одной операции,
  /// легшие в обратном порядке, оставили бы старую.
  late Future<void> _loadFuture;

  @override
  List<FinanceEntry> build() {
    _repository = ref.watch(financeRepositoryProvider);
    _sync = ref.watch(syncMutationObserverProvider);
    _loadFuture = _load(ref);
    return const [];
  }

  Future<void> load() => _loadFuture;

  Future<void> _load(Ref source) async {
    final entries = await _repository.loadAll();
    if (source.mounted) state = _sorted(entries);
  }

  Future<void> add(FinanceEntry entry) => _put(entry, creating: true);

  Future<void> update(FinanceEntry entry) => _put(entry, creating: false);

  Future<void> _put(FinanceEntry entry, {required bool creating}) async {
    await ref.inSameDiary(_loadFuture);
    await _commit(() {
      final current = state.where((row) => row.id == entry.id).firstOrNull;
      if (!creating && current == null) {
        throw StateError('Finance entry no longer exists');
      }
      if (creating && current != null) {
        if (identical(current, entry) ||
            jsonEncode(current.toJson()) == jsonEncode(entry.toJson())) {
          return state;
        }
        throw StateError('Finance entry already exists');
      }
      return _sorted([
        for (final row in state)
          if (row.id != entry.id) row,
        entry,
      ]);
    }, (next) async {
      if (!identical(state, next)) await _repository.upsertAll([entry]);
    }, onSaved: _sync.financeEntriesChanged);
  }

  /// Если чек уже учтён в закупке, отдельная операция не нужна.
  Future<({FinanceEntry? entry, bool added})> importReceipt(
    FinanceReceipt receipt, {
    required String category,
  }) async {
    final repository = _repository;
    final sync = _sync;
    await ref.inSameDiary(_loadFuture);
    final source = ref;
    final id = await source.inSameDiary(financeReceiptEntryId(receipt));
    return ref.writeDiary(() async {
      if (!ref.mounted || !identical(repository, _repository)) {
        throw StateError('Finance storage changed while importing a receipt');
      }
      final holder = await source.inSameDiary(source
          .read(shoppingListsControllerProvider.notifier)
          .holderOfReceipt(id));
      if (holder != null) return (entry: null, added: false);
      final existing = state.where((entry) => entry.id == id).firstOrNull;
      if (existing != null) return (entry: existing, added: false);

      final now = DateTime.now();
      final entry = FinanceEntry(
        id: id,
        kind: FinanceEntryKind.expense,
        amount: receipt.amount,
        currencyCode: FinanceReceipt.currencyCode,
        category: category,
        occurredOn: receipt.occurredOn,
        createdAt: now,
        updatedAt: now,
      );
      await repository.upsertAll([entry]);
      if (ref.mounted && identical(repository, _repository)) {
        state = _sorted([...state, entry]);
        sync.financeEntriesChanged();
      }
      return (entry: entry, added: true);
    }, recover: () => _load(source));
  }

  /// Вызывается из очереди закупки. Повторно вставать в неё нельзя:
  /// оба состояния публикуются только после записи обеих частей.
  Future<void> saveShoppingCheckout(ShoppingCheckout checkout) async {
    final source = ref;
    final sync = _sync;
    final repository = _repository;
    final List<FinanceEntry> saved;
    try {
      saved = await checkout.save(repository, state, sync.financeEntryDeleted);
    } catch (_) {
      if (source.mounted) {
        try {
          await _load(source);
        } catch (_) {
          if (source.mounted) source.invalidateSelf();
        }
      }
      rethrow;
    }
    if (!source.mounted) return;
    state = _sorted(saved);
    sync.financeEntriesChanged();
  }

  Future<void> delete(String id) async {
    await ref.inSameDiary(_loadFuture);
    final deletedAt = DateTime.now();
    await ref.inSameDiary(_sync.financeEntryDeleted(id, deletedAt));
    await _commit(
      () => [
        for (final entry in state)
          if (entry.id != id) entry
      ],
      (_) => _repository.deleteAll([id]),
    );
  }

  Future<void> replaceAll(List<FinanceEntry> entries) async {
    await ref.inSameDiary(_loadFuture);
    await _replaceState(() => entries);
  }

  Future<void> replaceAllFromSync(
    List<FinanceEntry> entries, {
    required List<FinanceEntry> baseline,
  }) async {
    await ref.inSameDiary(_loadFuture);
    await _replaceState(() => mergeSyncedEntities(
          incoming: entries,
          current: state,
          baseline: baseline,
          idOf: (entry) => entry.id,
          updatedAtOf: (entry) => entry.updatedAt,
        ));
  }

  /// Вся разница определяется внутри очереди, после предыдущей правки.
  Future<void> _replaceState(List<FinanceEntry> Function() entries) =>
      _commit(() => _sorted(entries()), (next) async {
        final repository = _repository;
        final changes = listChanges(
          before: state,
          after: next,
          idOf: (entry) => entry.id,
          toJson: (entry) => entry.toJson(),
        );
        await repository.upsertAll(changes.upserts);
        await repository.deleteAll(changes.removedIds);
      });

  Future<void> _commit(
    List<FinanceEntry> Function() change,
    Future<void> Function(List<FinanceEntry>) save, {
    void Function()? onSaved,
  }) =>
      ref.commitDiary<List<FinanceEntry>>(
        change: change,
        save: save,
        reload: () async => _sorted(await _repository.loadAll()),
        publish: (entries) => state = entries,
        onSaved: onSaved,
      );

  List<FinanceEntry> _sorted(List<FinanceEntry> entries) {
    return [...entries]..sort((a, b) {
        final date = b.occurredOn.compareTo(a.occurredOn);
        return date != 0 ? date : b.createdAt.compareTo(a.createdAt);
      });
  }
}
