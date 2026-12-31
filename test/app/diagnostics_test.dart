import 'dart:io';

import 'package:ez_data/ez_data.dart';
import 'package:ezhednevnik_v2/main.dart' show startDiagnostics;
import 'package:ezhednevnik_v2/src/app/local_diary_operations.dart';
import 'package:ezhednevnik_v2/src/features/security/state/security_gate_controller.dart';
import 'package:ezhednevnik_v2/src/features/security/state/security_provider.dart';
import 'package:ezhednevnik_v2/src/platform/android/android_diagnostics.dart';
import 'package:ezhednevnik_v2/src/shared/state/error_journal_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/provider_test_support.dart';
import '../support/widget_test_harness.dart';

class _Unreachable extends UnlockedSecurityService {
  @override
  Future<bool> hasPin() => throw StateError('private-code');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late ErrorJournal journal;
  const channel = MethodChannel('ezhednevnik_v2/diagnostics');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() {
    root = Directory.systemTemp.createTempSync('test-log');
    journal = ErrorJournal(directory: root.path);
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(channel, null);
    root.deleteSync(recursive: true);
  });

  test('only diagnostic builds change handlers and read Android exits',
      () async {
    const enabled = bool.fromEnvironment('DIARY_DIAGNOSTICS');
    // У TestPlatformDispatcher в Flutter 3.44 присваивание onError
    // ничего не меняет. Здесь нужен настоящий диспетчер изолята.
    final dispatcher = PlatformDispatcher.instance;
    final flutter = FlutterError.onError;
    final platform = dispatcher.onError;
    addTearDown(() {
      FlutterError.onError = flutter;
      dispatcher.onError = platform;
    });
    var count = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      count++;
      return {'version': '1.3.0+18', 'api': 34, 'exits': []};
    });
    final result = startDiagnostics(dispatcher);
    await Future<void>.delayed(Duration.zero);
    expect(result != null, enabled);
    expect(identical(FlutterError.onError, flutter), !enabled);
    expect(identical(dispatcher.onError, platform), !enabled);
    expect(count, enabled ? 1 : 0);
  });

  test('without application wiring no journal is created', () {
    expect(testContainer().read(errorJournalProvider), isNull);
  });

  test('with logging off a failed write stays failed and can be retried',
      () async {
    final app = testContainer();
    final run = app.read(Provider((ref) => ref.writeDiary<int>));
    final error = StateError('failed save');
    await expectLater(run(() async => throw error), throwsA(same(error)));
    expect(await run(() async => 3), 3);
  });

  test(
      'Android exits are selected once per reason and timestamp, unknown events are ignored',
      () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'recentFailures');
      expect(call.arguments, isNull);
      return {
        'api': 34,
        'version': '1.3.0+18',
        'exits': [
          for (final reason in [
            'crash',
            'notResponding',
            'nativeCrash',
            'initialization',
            'owner-stopped'
          ])
            {
              'at': 1760000000000,
              'reason': reason,
              'description': 'private-token'
            },
          {'at': -1, 'reason': 'crash'},
          {'at': 'private-name', 'reason': 'notResponding'},
          null,
        ],
      };
    });
    await collectAndroidFailures(journal);
    final second = ErrorJournal(directory: root.path);
    await collectAndroidFailures(second);
    final log = await second.read();
    for (final exit in ProcessFailure.values) {
      expect(RegExp('android ${exit.name}').allMatches(log), hasLength(1));
    }
    expect(log, isNot(contains('private')));
    expect(log, isNot(contains('owner-stopped')));
    expect(log, contains('1.3.0+18'));
    expect(log, contains('2025-10-09T08:53:20.000Z'));
  });

  test('a platform failure does not stop startup or expose its description',
      () async {
    messenger.setMockMethodCallHandler(
        channel,
        (call) async => throw PlatformException(
            code: 'private-key', details: 'private-message'));
    await collectAndroidFailures(journal);
    final log = await journal.read();
    expect(log, contains('android PlatformException'));
    expect(log, isNot(contains('private')));
  });

  test('a failing provider logs no provider name or value', () async {
    final container =
        ProviderContainer.test(observers: [JournalObserver(journal)]);
    final broken = Provider<int>((_) => throw StateError('private-account'),
        name: 'private-name');
    expect(() => container.read(broken), throwsA(anything));
    final log = await journal.read();
    expect(log, contains('provider StateError'));
    expect(log, isNot(contains('private')));
  });

  test('a failed save keeps its exception and the next write completes',
      () async {
    final error = StateError('private-sum');
    final app = testContainer(
        overrides: [errorJournalProvider.overrideWithValue(journal)]);
    final save = Provider((ref) => ref.writeDiary<int>);
    final run = app.read(save);
    await expectLater(run(() async => throw error), throwsA(same(error)));
    expect(await run(() async => 7), 7);
    final log = await journal.read();
    expect(log, contains('save StateError'));
    expect(log, isNot(contains('private')));
  });

  test('startup protection still blocks an inaccessible diary', () async {
    final app = testContainer(
        overrides: [securityServiceProvider.overrideWithValue(_Unreachable())]);
    final session = app.read(securitySessionProvider.notifier);
    final gate = SecurityGateController(session, journal: journal);
    addTearDown(gate.dispose);
    await gate.load();
    expect(gate.startupError, isNotNull);
    expect(session.state.canReadData, isFalse);
    final log = await journal.read();
    expect(log, contains('security StateError'));
    expect(log, isNot(contains('private')));
  });
}
