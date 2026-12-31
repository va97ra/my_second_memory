import 'dart:async';

import 'package:ez_data/ez_data.dart';
import 'package:ezhednevnik_v2/src/app/local_storage_scope_provider.dart';
import 'package:ezhednevnik_v2/src/features/security/state/security_gate_controller.dart';
import 'package:ezhednevnik_v2/src/features/security/state/security_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/provider_test_support.dart';
import '../../support/test_restore_journal.dart';
import '../../support/widget_test_harness.dart';

class _SlowSettings extends UnlockedSecurityService {
  final response = Completer<bool>();
  int calls = 0;

  @override
  Future<bool> hasPin() async => ++calls == 1 ? response.future : false;
}

class _SlowJournal extends TestRestoreJournal {
  final response = Completer<String?>();
  int reads = 0;

  @override
  Future<String?> read() async => ++reads == 1 ? response.future : super.read();
}

class _Store extends TestLocalStorageScope {
  final _journal = _SlowJournal();
  @override
  _SlowJournal get restoreJournal => _journal;
}

void main() {
  late SecuritySessionController session;
  late SecurityGateController gate;

  void start(SecurityService service, [TestLocalStorageScope? store]) {
    final app = testContainer(overrides: [
      securityServiceProvider.overrideWithValue(service),
      if (store != null) localStorageScopeProvider.overrideWithValue(store),
    ]);
    session = app.read(securitySessionProvider.notifier);
    gate = SecurityGateController(session);
    addTearDown(gate.dispose);
  }

  testWidgets(
      'a late settings reply cannot enable sync behind the retry screen',
      (tester) async {
    final settings = _SlowSettings();
    start(settings);
    final first = gate.load();
    await tester.pump(const Duration(seconds: 9));
    await first;
    expect(gate.startupError, isNotNull);
    expect(session.state.canReadData, isFalse);
    settings.response.complete(false);
    await tester.pump();
    expect(session.state.canReadData, isFalse);
    await gate.load();
    expect(session.state.canReadData, isTrue);
    expect(gate.startupError, isNull);
  });

  testWidgets('a retry can finish before the expired reply', (tester) async {
    final settings = _SlowSettings();
    start(settings);
    final first = gate.load();
    await tester.pump(const Duration(seconds: 9));
    await first;
    await gate.load();
    settings.response.complete(true);
    await tester.pump();
    expect(gate.startupError, isNull);
    expect(session.state.canReadData, isTrue);
    expect(session.state.hasPin, isFalse);
  });

  testWidgets('a double click on Retry does not start two sessions',
      (tester) async {
    final settings = _SlowSettings();
    start(settings);
    final first = gate.load();
    final duplicate = gate.load();
    await tester.pump();
    expect(settings.calls, 1);
    expect(session.state.canReadData, isFalse);
    settings.response.complete(false);
    await Future.wait([first, duplicate]);
    expect(session.state.canReadData, isTrue);
  });

  testWidgets('a slow recovery keeps access closed until verification finishes',
      (tester) async {
    final store = _Store();
    start(UnlockedSecurityService(), store);
    final first = gate.load();
    await tester.pump();
    expect(store.restoreJournal.reads, 1);
    await tester.pump(const Duration(seconds: 9));
    expect(session.state.canReadData, isFalse);
    expect(gate.startupError, isNull);
    expect(gate.isLoading, isTrue);
    store.restoreJournal.response.complete(null);
    await first;
    expect(gate.isLoading, isFalse);
    expect(session.state.canReadData, isTrue);
  });

  testWidgets('lock during startup does not suggest creating a new PIN',
      (tester) async {
    final settings = _SlowSettings();
    start(settings);
    final first = gate.load();
    session.lock();
    settings.response.complete(false);
    await first;
    expect(session.state.canReadData, isFalse);
    expect(gate.startupError, isNotNull);
    await gate.load();
    expect(session.state.canReadData, isTrue);
  });
}
