import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ez_domain/ez_domain.dart';
import 'package:ez_data/ez_data.dart';
import '../../../app/local_diary_operations.dart';
import '../../../shared/state/encrypted_media_provider.dart';
import '../../../shared/state/error_journal_provider.dart';
import '../../security/security.dart';
import 'sync_data_sources.dart';
import 'sync_providers.dart';
import 'sync_runner.dart';
import 'sync_scheduler.dart';
import 'sync_state.dart';

class SyncController extends Notifier<SyncState> {
  late SyncRemoteStore? _remote;
  late SyncKeyStore _keyStore;
  late SyncTombstoneStore _tombstones;
  late SyncDataSources _data;
  late SyncScheduler _scheduler;
  final SyncVaultCrypto _vaultCrypto = const SyncVaultCrypto();

  /// Облако, прочитанное прошлыми прогонами этого входа: следующий прогон
  /// дочитывает только новое.
  final _snapshot = CloudSnapshot();
  StreamSubscription<void>? _authSubscription;
  Future<void>? _activeSync;
  Future<void>? _activeAuthTransition;
  bool _loaded = false;
  bool _syncAgain = false;

  /// Приложение в фоне: прогоны по таймеру и по сообщениям облака ждут,
  /// пока его вернут, — свёрнутому приложению показывать нечего.
  bool _hidden = false;

  /// Идёт выход из аккаунта: новых прогонов нет, идущий доделывается.
  bool _signingOut = false;

  @override
  SyncState build() {
    final remote = ref.watch(syncRemoteStoreProvider);
    _remote = remote == null ? null : TimedSyncRemoteStore(remote);
    _keyStore = ref.watch(syncKeyStoreProvider);
    _tombstones = ref.watch(syncTombstoneStoreProvider);
    _data = ref.watch(syncDataSourcesProvider);
    _scheduler = SyncScheduler(
      run: syncNow,
      canRun: () => state.isConnected && _canAccessLocalData(),
    );
    // Ключ хранилища стирается из памяти вместе с контроллером.
    AppCipher? cipher;
    listenSelf((_, next) => cipher = next.cipher);
    ref.onDispose(() {
      _stopAutomaticSync();
      _authSubscription?.cancel();
      cipher?.destroy();
    });
    return remote == null
        ? const SyncState.unconfigured()
        : const SyncState(status: SyncStatus.loading);
  }

  /// Локальные данные можно читать: замок открыт или его нет.
  bool _canAccessLocalData() => ref.read(securitySessionProvider).canReadData;

  /// Приехали новые файлы вложений. Экран, который уже показал пустое место,
  /// сам о них не узнает — его нужно попросить перечитать.
  void _onMediaArrived() => ref.invalidate(mediaBytesProvider);

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    final remote = _remote;
    if (remote == null) return;
    try {
      final userId = remote.currentUserId;
      if (userId == null) {
        state = const SyncState(status: SyncStatus.signedOut);
      } else {
        final cipher = await _keyStore.read(userId);
        if (cipher == null) {
          final profile = await remote.fetchVaultProfile();
          state = SyncState(
            status: SyncStatus.needsVault,
            email: remote.currentUserEmail,
            vaultExists: profile != null,
          );
        } else {
          _setReady(cipher);
          schedule(const Duration(milliseconds: 100));
        }
      }
    } catch (error, stack) {
      _setError(error, stack);
    }
    _startAuthListener();
  }

  Future<bool> signInWithGoogle() {
    return _attemptSignIn((remote) async {
      final launched = await remote.signInWithGoogle();
      if (!launched) {
        throw StateError('Could not open Google sign in');
      }
      if (remote.currentUserId != null) {
        await _handleAuthenticatedSession();
      } else {
        // Браузер открылся, но вернулся без сессии: ждём, пока человек
        // закончит вход, и не показываем это ошибкой.
        state = const SyncState(status: SyncStatus.signedOut);
      }
      return true;
    });
  }

  /// Общий ход входа: пометить ожидание, выполнить шаг, свернуть любую
  /// неудачу в состояние ошибки.
  Future<bool> _attemptSignIn(
    Future<bool> Function(SyncRemoteStore remote) step,
  ) async {
    final remote = _requireRemote();
    state = state.copyWith(status: SyncStatus.loading, clearError: true);
    try {
      return await step(remote);
    } catch (error, stack) {
      _setError(error, stack);
      return false;
    }
  }

  Future<bool> connectVault(String password) {
    return _openVault((remote, hold) async {
      final profile = await remote.fetchVaultProfile();
      if (profile != null) {
        hold(await _vaultCrypto.unlock(profile, password));
        return null;
      }
      final created = await _vaultCrypto.create(password);
      hold(created.cipher);
      await remote.createVaultProfile(created.profile);
      return created.recoveryCode;
    });
  }

  Future<bool> connectVaultWithRecoveryCode(String recoveryCode) {
    return _openVault((remote, hold) async {
      final profile = await remote.fetchVaultProfile();
      if (profile == null) {
        throw const FormatException('Synchronization vault does not exist');
      }
      hold(await _vaultCrypto.unlockWithRecoveryCode(profile, recoveryCode));
      return null;
    });
  }

  /// Общий ход подключения хранилища.
  ///
  /// [open] сообщает готовый ключ через `hold` сразу, как только тот создан:
  /// если следующий шаг сорвётся, ключ нужно уничтожить, а не оставить
  /// лежать в памяти. Возвращённый код восстановления показывается один раз.
  Future<bool> _openVault(
    Future<String?> Function(
      SyncRemoteStore remote,
      void Function(AppCipher cipher) hold,
    ) open,
  ) async {
    final remote = _requireRemote();
    final userId = remote.currentUserId;
    if (userId == null) return false;
    state = state.copyWith(status: SyncStatus.loading, clearError: true);
    AppCipher? cipher;
    try {
      final recoveryCode = await open(remote, (opened) => cipher = opened);
      await _keyStore.save(userId, cipher!);
      _setReady(cipher!, recoveryCode: recoveryCode);
      await syncNow();
      return true;
    } catch (error, stack) {
      cipher?.destroy();
      _setError(error, stack, needsVault: true);
      return false;
    }
  }

  Future<void> syncNow() {
    if (_signingOut) return Future.value();
    final active = _activeSync;
    if (active != null) {
      _syncAgain = true;
      return active;
    }
    if (!_canAccessLocalData() ||
        state.cipher == null ||
        _remote?.currentUserId == null) {
      return Future.value();
    }
    final future =
        ref.read(localDiaryOperationsProvider.notifier).synchronize(() async {
      // Пока шёл перенос, дневник могли закрыть или выйти из аккаунта.
      if (!ref.mounted ||
          _signingOut ||
          !_canAccessLocalData() ||
          state.cipher == null ||
          _remote?.currentUserId == null) {
        return;
      }
      await _runSyncUntilIdle();
    });
    _activeSync = future;
    return future.whenComplete(() => _activeSync = null);
  }

  Future<void> _runSyncUntilIdle() async {
    do {
      _syncAgain = false;
      await _runSync();
    } while (_syncAgain &&
        !_signingOut &&
        _canAccessLocalData() &&
        state.cipher != null &&
        _remote?.currentUserId != null);
  }

  Future<void> _runSync() async {
    state = state.copyWith(status: SyncStatus.syncing, clearError: true);
    final source = ref;
    final localKey = source.read(securitySessionProvider).cipher;
    final vault = state.cipher!;
    final userId = _remote?.currentUserId;
    void checkSession() {
      if (!source.mounted ||
          !_canAccessLocalData() ||
          !identical(source.read(securitySessionProvider).cipher, localKey) ||
          !identical(state.cipher, vault) ||
          _remote?.currentUserId != userId) {
        throw const _SessionClosed();
      }
    }

    try {
      if (userId != null) await _tombstones.adoptSignedOut(userId);
      final result = await SyncRunner(
        remote: _remote!,
        tombstones: _tombstones,
        data: _data,
        atRestCipher: localKey,
        checkSession: checkSession,
        snapshot: _snapshot,
      ).run(vault);
      state = state.copyWith(
        status: SyncStatus.ready,
        lastResult: result,
        clearError: true,
      );
      unawaited(ref.read(lastSyncProvider.notifier).save(DateTime.now()));
      if (result.mediaDownloaded > 0) _onMediaArrived();
    } on _SessionClosed {
      // Закрытие дневника не означает успешный обмен. Повтор после входа
      // перечитает облако и не будет использовать данные прежней сессии.
      if (source.mounted && identical(state.cipher, vault)) {
        _snapshot.clear();
        state = state.copyWith(status: SyncStatus.ready);
      }
    } catch (error, stack) {
      if (!source.mounted) return;
      _setError(error, stack);
    }
  }

  void schedule([Duration delay = const Duration(milliseconds: 900)]) =>
      _scheduler.schedule(delay);

  /// Пока данные заперты PIN-ом, читать их нечем: ждём разблокировки.
  void localDataAvailabilityChanged(bool isAvailable) {
    if (!isAvailable) {
      _scheduler.cancelPending();
      return;
    }
    schedule(Duration.zero);
  }

  /// Удаление запоминается и без входа в аккаунт: тогда оно ждёт входа в
  /// отдельном списке, см. [SyncTombstoneStore.adoptSignedOut].
  Future<void> recordDeletion(
    SyncEntityKind kind,
    String id,
    DateTime deletedAt,
  ) async {
    if (_remote == null) return;
    await _tombstones.markDeleted(_deletionOwner, id, deletedAt, kind: kind);
    if (state.isConnected) schedule();
  }

  Future<Map<String, DateTime>> deletionTimes(SyncEntityKind kind) async {
    if (_remote == null) return const {};
    return _tombstones.read(_deletionOwner, kind: kind);
  }

  String get _deletionOwner =>
      _remote?.currentUserId ?? SyncTombstoneStore.signedOutOwner;

  /// Выход дожидается идущего прогона: тот держит ключ, и уничтожить ключ
  /// под ним значило бы оборвать прогон ошибкой, которая перезаписала бы
  /// состояние «вышел».
  Future<void> signOut() async {
    _signingOut = true;
    try {
      await _signOut();
    } finally {
      _signingOut = false;
    }
  }

  Future<void> _signOut() async {
    _stopAutomaticSync();
    await _activeSync;
    final userId = _remote?.currentUserId;
    final previousCipher = state.cipher;
    try {
      await _remote?.signOut();
    } catch (error, stack) {
      _setError(error, stack);
      _startAutomaticSync();
      return;
    }
    if (userId != null) {
      try {
        await _keyStore.delete(userId);
      } catch (_) {
        // The remote session is already closed; never retain an active cipher.
      }
    }
    state = const SyncState(status: SyncStatus.signedOut);
    unawaited(ref.read(lastSyncProvider.notifier).clear());
    _snapshot.clear();
    previousCipher?.destroy();
  }

  Future<void> _afterAuthentication() async {
    final remote = _requireRemote();
    final userId = remote.currentUserId!;
    final localCipher = await _keyStore.read(userId);
    if (localCipher != null) {
      _setReady(localCipher);
      schedule(const Duration(milliseconds: 100));
      return;
    }
    final profile = await remote.fetchVaultProfile();
    state = SyncState(
      status: SyncStatus.needsVault,
      email: remote.currentUserEmail,
      vaultExists: profile != null,
    );
  }

  void _startAuthListener() {
    _authSubscription ??= _remote?.watchAuthenticatedSession().listen(
          (_) => unawaited(_handleAuthenticatedSession()),
          onError: (Object error, StackTrace stackTrace) =>
              _setError(error, stackTrace),
        );
  }

  Future<void> _handleAuthenticatedSession() {
    final active = _activeAuthTransition;
    if (active != null) return active;
    final future = _processAuthenticatedSession();
    _activeAuthTransition = future;
    return future.whenComplete(() => _activeAuthTransition = null);
  }

  Future<void> _processAuthenticatedSession() async {
    if (_remote?.currentUserId == null || state.isConnected) return;
    try {
      await _afterAuthentication();
    } catch (error, stack) {
      _setError(error, stack);
    }
  }

  void _setReady(AppCipher cipher, {String? recoveryCode}) {
    final previousCipher = state.cipher;
    state = SyncState(
      status: SyncStatus.ready,
      email: _remote?.currentUserEmail,
      cipher: cipher,
      recoveryCode: recoveryCode,
    );
    if (!identical(previousCipher, cipher)) {
      previousCipher?.destroy();
      // Слепки в облаке зашифрованы ключом хранилища: с другим ключом
      // прочитанное прежде читается заново.
      _snapshot.clear();
    }
    _startAutomaticSync();
  }

  /// Приложение ушло в фон.
  void appHidden() {
    _hidden = true;
    _stopAutomaticSync();
  }

  /// Приложение вернули: таймер и подписка на облако снова работают.
  /// Сам прогон при возвращении запускает тот, кто следит за приложением.
  void appShown() {
    _hidden = false;
    if (state.isConnected) _startAutomaticSync();
  }

  /// Сообщение облака о нашей же отправке новостей не несёт и прогона не
  /// запускает.
  void _startAutomaticSync() {
    if (_hidden) return;
    _scheduler.start(
      _remote?.watchChanges().where((change) => !_snapshot.isOwnEcho(change)),
    );
  }

  void _stopAutomaticSync() => _scheduler.stop();

  void _setError(Object error, StackTrace stack, {bool needsVault = false}) {
    if (!ref.mounted) return;
    ref.read(errorJournalProvider)?.capture(ErrorArea.sync, error, stack);
    state = state.copyWith(
      status: needsVault ? SyncStatus.needsVault : SyncStatus.error,
      error: error.toString(),
    );
  }

  SyncRemoteStore _requireRemote() {
    final remote = _remote;
    if (remote == null) throw StateError('Supabase is not configured');
    return remote;
  }
}

class _SessionClosed implements Exception {
  const _SessionClosed();
}
