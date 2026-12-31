import 'dart:convert';
import 'dart:ui' show Locale;

import 'package:ez_core/ez_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart'
    show AndroidAuthMessages;

import 'app_cipher.dart';
import 'pin_attempt_limit.dart';
import 'pin_credential.dart';

class SecurityService {
  SecurityService({
    FlutterSecureStorage? storage,
    LocalAuthentication? localAuthentication,
    AppStrings Function()? strings,
    DateTime Function()? clock,
  }) : this._(
          storage ??
              const FlutterSecureStorage(
                aOptions: AndroidOptions(
                  resetOnError: false,
                  migrateOnAlgorithmChange: true,
                  migrateWithBackup: true,
                ),
              ),
          localAuthentication ?? LocalAuthentication(),
          strings ?? () => AppStrings(const Locale('ru')),
          clock,
        );

  SecurityService._(
    this._storage,
    this._localAuthentication,
    this._strings,
    DateTime Function()? clock,
  ) : _attempts = PinAttemptLimit(_storage, clock: clock);

  static const _pinKey = 'app_pin_v1';
  static const _pinHashKey = 'app_pin_hash_v2';
  static const _pinSaltKey = 'app_pin_salt_v2';
  static const _biometricsEnabledKey = 'biometrics_enabled_v1';
  static const _biometricCipherKey = 'biometric_cipher_key_v1';
  static const _setupCompletedKey = 'security_setup_completed_v1';
  static const _transferKey = 'diary_pin_transfer_v1';

  final FlutterSecureStorage _storage;
  final LocalAuthentication _localAuthentication;
  final PinAttemptLimit _attempts;
  final AppStrings Function() _strings;

  /// Сколько ещё ждать до следующей попытки PIN; `null` — пробовать можно.
  Future<Duration?> pinRetryDelay() => _attempts.remaining();

  Future<bool> hasPin() async {
    return (await _storage.read(key: _pinHashKey)) != null ||
        (await _storage.read(key: _pinKey)) != null;
  }

  Future<bool> setupCompleted() async {
    return await _storage.read(key: _setupCompletedKey) == 'true';
  }

  /// При аварийном выходе наличие PIN решает, какое хранилище восстановить.
  /// Пока запись есть, следующий вход сначала завершит защиту данных.
  Future<void> beginTransfer() async {
    await _storage.write(key: _transferKey, value: 'pending');
    if (!await transferPending()) throw StateError('Transfer was not recorded');
  }

  Future<bool> transferPending() async =>
      await _storage.read(key: _transferKey) != null;

  Future<void> finishTransfer() => _storage.delete(key: _transferKey);

  bool _changingPin = false;

  /// Создание нового PIN и смена существующего — разные операции:
  /// повторное создание потеряло бы ключ накопленных данных.
  Future<void> setPin(String pin) => _exclusiveChange(() async {
        if (await hasPin()) throw StateError('A PIN already exists');
        await _createPin(pin);
      });

  Future<void> _createPin(String pin) async {
    final data = AppCipher.random();
    try {
      await beginTransfer();
      await _saveCredential(pin, data);
      await _storage.write(key: _setupCompletedKey, value: 'true');
      await _storage.delete(key: _pinKey);
    } finally {
      data.destroy();
    }
  }

  Future<void> changePin(String pin, AppCipher data) =>
      _exclusiveChange(() async {
        final previous = await _storage.read(key: _pinHashKey);
        if (previous == null ||
            !await PinCredential.parse(previous).matches(data)) {
          throw StateError('The diary must be unlocked with its current key');
        }
        await _attempts.reset();
        await _saveCredential(pin, data);
        // Старому формату до успешной записи нужна его соль.
        await _storage.delete(key: _pinSaltKey);
        await _storage.delete(key: _pinKey);
      });

  Future<void> _exclusiveChange(Future<void> Function() action) async {
    if (_changingPin) throw StateError('PIN change in progress');
    _changingPin = true;
    try {
      await action();
    } finally {
      _changingPin = false;
    }
  }

  Future<void> _saveCredential(String pin, AppCipher data) async {
    final encoded = await PinCredential.seal(pin, data);
    if (data.isDestroyed) throw StateError('Session expired');
    // И старый, и новый формат используют одно поле наличия PIN.
    // Даже если платформа потеряла ответ на запись, перечитываем итог.
    try {
      await _storage.write(key: _pinHashKey, value: encoded);
    } on Object {
      if (await _storage.read(key: _pinHashKey) != encoded) rethrow;
      return;
    }
    if (await _storage.read(key: _pinHashKey) != encoded) {
      throw StateError('PIN was not stored');
    }
  }

  Future<bool> verifyPin(String pin) async {
    final cipher = await unlockWithPin(pin);
    cipher?.destroy();
    return cipher != null;
  }

  /// Ключ данных по PIN или `null`, если PIN неверен или после череды
  /// ошибок ещё не прошло ожидание ([pinRetryDelay]). Пока замок ждёт, PIN
  /// не проверяется вовсе: перебор не должен получать ответа.
  Future<AppCipher?> unlockWithPin(String pin) async {
    if (await _attempts.remaining() != null) return null;
    final cipher = await _checkPin(pin);
    if (cipher == null) {
      await _attempts.recordFailure();
    } else {
      await _attempts.reset();
    }
    return cipher;
  }

  Future<AppCipher?> _checkPin(String pin) async {
    final record = await _storage.read(key: _pinHashKey);
    if (record != null) {
      return PinCredential.parse(record,
              legacySalt: await _storage.read(key: _pinSaltKey))
          .unlock(pin);
    }
    final legacyPin = await _storage.read(key: _pinKey);
    if (legacyPin == null || legacyPin != pin) return null;
    await _exclusiveChange(() => _createPin(pin));
    final migrated = await _storage.read(key: _pinHashKey);
    if (migrated == null) throw StateError('Missing PIN credential');
    return PinCredential.parse(migrated).unlock(pin);
  }

  Future<void> clearPin() => _exclusiveChange(() async {
        await _attempts.reset();
        await setBiometricsEnabled(false);
        await _storage.write(key: _setupCompletedKey, value: 'true');
        await _storage.delete(key: _pinKey);
        // До удаления записи PIN можно снова открыть прежним ключом.
        // Если пропал ответ платформы, сверяем фактическое состояние.
        try {
          await _storage.delete(key: _pinHashKey);
        } on Object {
          if (await hasPin()) rethrow;
        }
        if (await hasPin()) throw StateError('PIN was not removed');
        await _storage.delete(key: _pinSaltKey);
        await finishTransfer();
      });

  Future<bool> biometricsEnabled() async {
    return await _storage.read(key: _biometricsEnabledKey) == 'true';
  }

  Future<bool> setBiometricsEnabled(
    bool enabled, {
    AppCipher? cipher,
    bool authenticate = true,
  }) async {
    if (!enabled) {
      await _storage.delete(key: _biometricsEnabledKey);
      await _storage.delete(key: _biometricCipherKey);
      return true;
    }
    if (!await hasPin() || cipher == null) {
      return false;
    }
    if (authenticate && !await authenticateWithBiometrics()) return false;
    await _storage.write(
      key: _biometricCipherKey,
      value: base64Encode(cipher.exportKeyBytes()),
    );
    await _storage.write(key: _biometricsEnabledKey, value: 'true');
    return true;
  }

  Future<AppCipher?> unlockWithBiometrics() async {
    if (!await biometricsEnabled()) {
      return null;
    }
    final ok = await authenticateWithBiometrics();
    if (!ok) {
      return null;
    }
    final encodedKey = await _storage.read(key: _biometricCipherKey);
    final verifier = await _storage.read(key: _pinHashKey);
    if (encodedKey == null || verifier == null) return null;
    try {
      final bytes = base64Decode(encodedKey);
      if (bytes.length != 32) return null;
      final data = AppCipher.fromKeyBytes(bytes);
      bytes.fillRange(0, bytes.length, 0);
      var verified = false;
      try {
        verified = await PinCredential.parse(verifier).matches(data);
        return verified ? data : null;
      } finally {
        if (!verified) data.destroy();
      }
    } on FormatException {
      return null;
    }
  }

  Future<bool> authenticateWithBiometrics() async {
    final enrolled = await _enrolledBiometrics();
    if (enrolled.isEmpty) return false;
    final strings = _strings();
    // Android обычно возвращает только классы strong/weak. Какой именно
    // датчик использовать, в этом случае подскажет системное окно.
    final (title, reason) =
        enrolled.every((type) => type == BiometricType.fingerprint)
            ? (strings.fingerprintSignIn, strings.touchSensor)
            : (strings.biometricSignIn, strings.confirmSignIn);
    const options =
        AuthenticationOptions(biometricOnly: true, useErrorDialogs: false);
    // `await` обязателен: без него отказ датчика (`LockedOut` после пяти
    // неудач) приходил бы уже за пределами `try` и ронял замок.
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        return await _localAuthentication.authenticate(
          localizedReason: reason,
          authMessages: [
            AndroidAuthMessages(
              // Название приложения уже написано на замке над этим окном.
              signInTitle: title,
              biometricHint: '',
              cancelButton: strings.cancel,
            ),
          ],
          options: options,
        );
      }
      return await _localAuthentication.authenticate(
        localizedReason: reason,
        options: options,
      );
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> canUseBiometrics() async =>
      (await _enrolledBiometrics()).isNotEmpty;

  Future<List<BiometricType>> _enrolledBiometrics() async {
    // Windows Hello в этой версии local_auth не поддерживает biometricOnly.
    if (kIsWeb || defaultTargetPlatform == TargetPlatform.windows) {
      return const [];
    }
    try {
      if (!await _localAuthentication.isDeviceSupported() ||
          !await _localAuthentication.canCheckBiometrics) {
        return const [];
      }
      return await _localAuthentication.getAvailableBiometrics();
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    } on UnsupportedError {
      return const [];
    }
  }
}
