import 'dart:convert';
import 'dart:ui' show Locale;

import 'package:ez_core/ez_core.dart';
import 'package:flutter/foundation.dart';
import 'package:local_auth_android/local_auth_android.dart'
    show AndroidAuthMessages;
import 'package:ez_data/ez_data.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';

class _Sensor extends LocalAuthentication {
  _Sensor(
      {this.enrolled = const [BiometricType.fingerprint], this.locked = false});

  final List<BiometricType> enrolled;
  final bool locked;
  int requests = 0;
  String? reason;
  AndroidAuthMessages? messages;
  AuthenticationOptions? receivedOptions;

  @override
  Future<bool> isDeviceSupported() async => true;

  @override
  Future<bool> get canCheckBiometrics async => true;

  @override
  Future<List<BiometricType>> getAvailableBiometrics() async => enrolled;

  @override
  Future<bool> authenticate({
    required String localizedReason,
    Iterable<Object?> authMessages = const [],
    AuthenticationOptions options = const AuthenticationOptions(),
  }) async {
    requests++;
    reason = localizedReason;
    messages = authMessages.whereType<AndroidAuthMessages>().firstOrNull;
    receivedOptions = options;
    if (locked) throw PlatformException(code: 'LockedOut');
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('Android names the action, not the app: the lock behind says it',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final sensor = _Sensor();
    final service = SecurityService(localAuthentication: sensor);
    expect(await service.authenticateWithBiometrics(), isTrue);
    expect(sensor.requests, 1);
    expect(sensor.messages?.signInTitle, 'Вход по отпечатку');
    expect(sensor.messages?.biometricHint, isEmpty);
    expect(sensor.messages?.cancelButton, 'Отмена');
    expect(sensor.reason, 'Приложите палец');
    expect(sensor.receivedOptions?.biometricOnly, isTrue);
    expect(sensor.receivedOptions?.useErrorDialogs, isFalse);
  });

  test('generic sensor class does not promise fingerprint authentication',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final sensor = _Sensor(enrolled: const [BiometricType.strong]);
    final service = SecurityService(
      localAuthentication: sensor,
      strings: () => AppStrings(const Locale('en')),
    );
    expect(await service.authenticateWithBiometrics(), isTrue);
    expect(sensor.messages?.signInTitle, 'Biometric sign-in');
    expect(sensor.reason, 'Confirm sign-in');
    expect(sensor.messages?.cancelButton, 'Cancel');
  });

  test('no enrollment or incompatible platform does not open a prompt',
      () async {
    for (final platform in [TargetPlatform.android, TargetPlatform.windows]) {
      debugDefaultTargetPlatformOverride = platform;
      final sensor = platform == TargetPlatform.android
          ? _Sensor(enrolled: const [])
          : _Sensor();
      final service = SecurityService(localAuthentication: sensor);
      expect(await service.canUseBiometrics(), isFalse);
      expect(await service.authenticateWithBiometrics(), isFalse);
      expect(sensor.requests, 0);
    }
  });

  test('only the current PIN key can open the diary after a sensor success',
      () async {
    final service = SecurityService(localAuthentication: _Sensor());
    await service.setPin('1234');
    final cipher = (await service.unlockWithPin('1234'))!;
    final record = await cipher.encryptString('Билеты');
    expect(await service.setBiometricsEnabled(true, cipher: cipher), isTrue);
    cipher.destroy();
    final key = (await service.unlockWithBiometrics())!;
    expect(await key.decryptString(record), 'Билеты');
    key.destroy();

    const storage = FlutterSecureStorage();
    const slot = 'biometric_cipher_key_v1';
    final current = (await service.unlockWithPin('1234'))!;
    await service.changePin('4321', current);
    current.destroy();
    final afterChange = (await service.unlockWithBiometrics())!;
    expect(await afterChange.decryptString(record), 'Билеты');
    afterChange.destroy();
    final foreign = base64Encode(List.filled(32, 7));
    for (final invalid in [foreign, 'not base64!', 'AA==', null]) {
      await storage.write(key: slot, value: invalid);
      expect(await service.unlockWithBiometrics(), isNull);
    }
    expect(await service.verifyPin('4321'), isTrue);
  });

  test('a locked out sensor is a refusal, not a crash', () async {
    final service = SecurityService(localAuthentication: _Sensor(locked: true));

    expect(await service.authenticateWithBiometrics(), isFalse);
  });

  test('unlocking with a locked out sensor gives no key', () async {
    final service = SecurityService(localAuthentication: _Sensor(locked: true));
    await service.setPin('1234');
    await service.setBiometricsEnabled(
      true,
      cipher: await service.unlockWithPin('1234'),
      authenticate: false,
    );

    expect(await service.unlockWithBiometrics(), isNull);
  });
}
