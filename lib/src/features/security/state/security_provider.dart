import 'package:ez_core/ez_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ez_data/ez_data.dart';
import '../../../app/diary_reload.dart';
import '../../../app/local_diary_operations.dart';
import '../../../app/local_storage_scope_provider.dart';
import '../../../app/locale/app_locale_controller.dart';
import 'security_session_state.dart';

export 'security_session_state.dart';

final securityServiceProvider = Provider<SecurityService>(
  (ref) => SecurityService(
    strings: () => AppStrings(ref.read(appLocaleControllerProvider)),
  ),
);

final securityDataMigrationServiceProvider =
    Provider<SecurityDataMigrationService>((ref) {
  return SecurityDataMigrationService(ref.watch(localStorageScopeProvider));
});

final securitySessionProvider =
    NotifierProvider<SecuritySessionController, SecuritySessionState>(
  SecuritySessionController.new,
);

class SecuritySessionController extends Notifier<SecuritySessionState> {
  late SecurityService _service;
  int _unlockRequest = 0;
  final _recovery = SequentialTaskQueue();

  @override
  SecuritySessionState build() {
    _service = ref.watch(securityServiceProvider);
    // Ключ живёт, пока он в состоянии: сменённый стирается из памяти сразу,
    // последний — вместе с сессией.
    AppCipher? current;
    listenSelf((previous, next) {
      current = next.cipher;
      final replaced = previous?.cipher;
      if (!identical(replaced, next.cipher)) replaced?.destroy();
    });
    ref.onDispose(() => current?.destroy());
    return const SecuritySessionState(ready: false);
  }

  Future<void> load() async {
    final request = ++_unlockRequest;
    // Просроченный ответ хранилища не должен сам включать синхронизацию.
    // У записи прежнего дневника свой срок — её нельзя обрывать таймером.
    final locked =
        await _readLock(_service).timeout(const Duration(seconds: 8));
    void checkActive() {
      if (!ref.mounted || request != _unlockRequest) {
        throw StateError('Startup was cancelled');
      }
    }

    checkActive();
    if (locked.canReadData) await _recover(null, request);
    checkActive();
    state = locked;
  }

  Future<SecuritySessionState> _readLock(SecurityService service) async {
    final hasPin = await service.hasPin();
    final setup = await service.setupCompleted();
    return SecuritySessionState(
      ready: hasPin || setup,
      setupCompleted: setup,
      hasPin: hasPin,
      biometricsEnabled: hasPin && await service.biometricsEnabled(),
    );
  }

  /// При неподтверждённом откате ни экран, ни облако не должны
  /// прочитать смесь разделов из двух разных дневников.
  void requireRecovery() {
    _unlockRequest++;
    state = const SecuritySessionState(ready: false, recoveryRequired: true);
  }

  Future<void> _recover(AppCipher? cipher, int request) =>
      _recovery.add(() async {
        if (!ref.mounted || request != _unlockRequest) return;
        final data = ref.read(securityDataMigrationServiceProvider);
        try {
          final recovered = await data.recoverInterruptedRestore(cipher);
          if (ref.mounted && (recovered || state.recoveryRequired)) {
            reloadDiary(ref.container, reopen: true);
          }
        } on Object {
          if (ref.mounted && request == _unlockRequest) requireRecovery();
          rethrow;
        }
      });

  Future<bool> unlockWithPin(String pin) async {
    return _unlock(_service.unlockWithPin(pin), biometric: false);
  }

  /// Задан ли PIN — без него замку нечего ждать.
  bool get hasPin => state.hasPin;

  Future<bool> canOfferBiometrics() async =>
      state.isUnlocked && state.hasPin && await _service.canUseBiometrics();

  /// Сколько ещё ждать до следующей попытки PIN; `null` — пробовать можно.
  Future<Duration?> pinRetryDelay() => _service.pinRetryDelay();

  Future<void> setPin(String pin) async {
    if (state.recoveryRequired || ref.read(localDiaryOperationsProvider)) {
      throw StateError('Diary operation in progress');
    }
    if (state.hasPin) {
      final data = state.cipher;
      if (!state.isUnlocked || data == null) {
        throw StateError('Unlock the diary first');
      }
      await _service.changePin(pin, data);
      return;
    }
    final request = ++_unlockRequest;
    await ref.read(localDiaryOperationsProvider.notifier).exclusive(() async {
      if (!ref.mounted || request != _unlockRequest) {
        throw StateError('Setup was cancelled');
      }
      try {
        await _service.setPin(pin);
        if (!await _unlock(_service.unlockWithPin(pin),
            biometric: false, creating: request)) {
          throw StateError('Could not open the new PIN');
        }
      } on Object {
        await _reloadAfterFailure();
        rethrow;
      }
    });
  }

  Future<void> _reloadAfterFailure() async {
    if (!ref.mounted) return;
    // Не возвращать старую сессию: запись ключа могла уже завершиться.
    state = const SecuritySessionState(hasPin: true, ready: false);
    await load();
  }

  Future<bool> setBiometricsEnabled(bool enabled) async {
    if (enabled && (!state.hasPin || state.cipher == null)) {
      return false;
    }
    final ok =
        await _service.setBiometricsEnabled(enabled, cipher: state.cipher);
    final active = await _service.biometricsEnabled();
    if (!ref.mounted) return false;
    state = state.copyWith(biometricsEnabled: active);
    return ok && state.biometricsEnabled == enabled;
  }

  Future<bool> disablePin(String pin) async {
    if (ref.read(localDiaryOperationsProvider) ||
        !state.hasPin ||
        !state.isUnlocked) {
      return false;
    }
    final request = ++_unlockRequest;
    final cipher = await _service.unlockWithPin(pin);
    if (cipher == null) return false;
    try {
      if (!ref.mounted || request != _unlockRequest) return false;
      return await ref
          .read(localDiaryOperationsProvider.notifier)
          .exclusive(() async {
        if (!ref.mounted || request != _unlockRequest) return false;
        final migration = ref.read(securityDataMigrationServiceProvider);
        try {
          await _service.beginTransfer();
          await migration.decryptToPlainData(cipher);
          await _service.clearPin();
          if (ref.mounted) {
            // Пока переносилась база, замок мог открыться снова. Даже
            // верный ответ от прежнего PIN больше не даёт права вернуть
            // ключ: его сохранённой копии уже нет.
            _unlockRequest++;
            state = const SecuritySessionState(setupCompleted: true);
            reloadDiary(ref.container, reopen: true);
          }
          return true;
        } on Object {
          await _reloadAfterFailure();
          rethrow;
        }
      });
    } finally {
      cipher.destroy();
    }
  }

  void lock() {
    _unlockRequest++;
    if (!state.isUnlocked && state.cipher == null) return;
    state = state.copyWith(isUnlocked: false, clearCipher: true);
  }

  Future<bool> unlockWithBiometrics() =>
      _unlock(_service.unlockWithBiometrics(), biometric: true);

  Future<bool> _unlock(Future<AppCipher?> result,
      {required bool biometric, int? creating}) async {
    final request = creating ?? ++_unlockRequest;
    final cipher = await result;
    if (cipher == null) return false;
    bool accepted = false;
    try {
      final active = biometric || await _service.biometricsEnabled();
      if (!ref.mounted || request != _unlockRequest) return false;
      if (creating == null) {
        await ref
            .read(localDiaryOperationsProvider.notifier)
            .replacementComplete;
        if (!ref.mounted || request != _unlockRequest) return false;
        await _recover(cipher, request);
        if (!ref.mounted || request != _unlockRequest) return false;
      }
      final transferred = await _service.transferPending();
      if (transferred) {
        if (!ref.mounted || request != _unlockRequest) return false;
        final migration = ref.read(securityDataMigrationServiceProvider);
        Future<void> finish() async {
          await migration.encryptPlainData(cipher: cipher);
          await _service.finishTransfer();
        }

        if (creating != null) {
          await finish();
        } else {
          await ref
              .read(localDiaryOperationsProvider.notifier)
              .exclusive(finish);
        }
      }
      if (!ref.mounted || request != _unlockRequest) return false;
      state = SecuritySessionState(
        setupCompleted: true,
        hasPin: true,
        isUnlocked: true,
        biometricsEnabled: active,
        cipher: cipher,
      );
      accepted = true;
      if (transferred) reloadDiary(ref.container, reopen: true);
      return true;
    } finally {
      if (!accepted) cipher.destroy();
    }
  }
}
