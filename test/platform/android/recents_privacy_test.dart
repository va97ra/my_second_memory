import 'package:ezhednevnik_v2/src/features/security/state/security_session_state.dart';
import 'package:ezhednevnik_v2/src/platform/android/recents_privacy.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('PIN скрывает карточку и после разблокировки, без PIN карточка доступна',
      () {
    const unknown = SecuritySessionState(ready: false);
    const locked = SecuritySessionState(hasPin: true);
    const open = SecuritySessionState(hasPin: true, isUnlocked: true);
    const recovery = SecuritySessionState(recoveryRequired: true);
    const noPin = SecuritySessionState();
    expect(unknown.privatePreview, isTrue);
    expect(locked.privatePreview, isTrue);
    expect(open.privatePreview, isTrue);
    expect(recovery.privatePreview, isTrue);
    expect(noPin.privatePreview, isFalse);
  });

  test('Android получает только признак скрытия без данных пользователя',
      () async {
    const channel = MethodChannel('ezhednevnik_v2/privacy');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final seen = <Object?>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'privatePreview');
      seen.add(call.arguments);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await setPrivatePreview(true);
    await setPrivatePreview(false);
    expect(seen, [true, false]);
  });
}
