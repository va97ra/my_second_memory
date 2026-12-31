import 'dart:async';

import 'package:ez_data/ez_data.dart';
import 'package:ezhednevnik_v2/src/features/security/state/security_provider.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../support/provider_test_support.dart';

class _SessionSecurityService extends SecurityService {
  @override
  Future<bool> setupCompleted() async => true;

  @override
  Future<bool> hasPin() async => true;

  @override
  Future<bool> biometricsEnabled() async => false;

  @override
  Future<AppCipher?> unlockWithPin(String pin) async {
    if (pin != '1234') return null;
    return AppCipher.fromPin(
      pin: pin,
      salt: List<int>.filled(16, 8),
    );
  }
}

class _DelayedSensor extends _SessionSecurityService {
  final result = Completer<AppCipher?>();
  @override
  Future<AppCipher?> unlockWithBiometrics() => result.future;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('a late biometric result cannot reopen a locked diary', () async {
    final service = _DelayedSensor();
    final controller = testContainer(overrides: [
      securityServiceProvider.overrideWithValue(service),
    ]).read(securitySessionProvider.notifier);
    await controller.load();
    final attempt = controller.unlockWithBiometrics();
    controller.lock();
    final cipher = AppCipher.fromKeyBytes(List.filled(32, 2));
    service.result.complete(cipher);
    expect(await attempt, isFalse);
    expect(cipher.isDestroyed, isTrue);
    expect(controller.state.canReadData, isFalse);
  });

  test('lock clears only the in-memory unlock session', () async {
    final controller = testContainer(overrides: [
      securityServiceProvider.overrideWithValue(_SessionSecurityService())
    ]).read(securitySessionProvider.notifier);
    await controller.load();
    expect(await controller.unlockWithPin('1234'), isTrue);
    final firstCipher = controller.state.cipher!;

    controller.lock();

    expect(controller.state.setupCompleted, isTrue);
    expect(controller.state.hasPin, isTrue);
    expect(controller.state.biometricsEnabled, isFalse);
    expect(controller.state.isUnlocked, isFalse);
    expect(controller.state.cipher, isNull);
    expect(firstCipher.isDestroyed, isTrue);

    expect(await controller.unlockWithPin('1234'), isTrue);
    expect(controller.state.isUnlocked, isTrue);
    expect(controller.state.cipher, isNot(same(firstCipher)));
  });

  test('wrong pin does not replace an unlocked session', () async {
    final controller = testContainer(overrides: [
      securityServiceProvider.overrideWithValue(_SessionSecurityService())
    ]).read(securitySessionProvider.notifier);
    await controller.load();
    await controller.unlockWithPin('1234');
    final cipher = controller.state.cipher!;

    expect(await controller.unlockWithPin('9999'), isFalse);

    expect(controller.state.isUnlocked, isTrue);
    expect(controller.state.cipher, same(cipher));
    expect(cipher.isDestroyed, isFalse);
  });
}
