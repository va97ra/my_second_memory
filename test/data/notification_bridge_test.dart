import 'dart:async';

import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/backup_test_support.dart' show memoryItem;

class _Legacy extends Fake implements FlutterLocalNotificationsPlugin {
  final cancelled = <int>[];
  NotificationAppLaunchDetails? launch;
  int starts = 0;

  @override
  Future<bool?> initialize({
    required InitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
    DidReceiveBackgroundNotificationResponseCallback?
        onDidReceiveBackgroundNotificationResponse,
  }) async {
    starts++;
    return true;
  }

  @override
  Future<NotificationAppLaunchDetails?>
      getNotificationAppLaunchDetails() async => launch;

  @override
  Future<void> cancel({required int id, String? tag}) async {
    cancelled.add(id);
  }
}

class _Android extends NotificationService {
  _Android(_Legacy legacy, bool Function() read)
      : super(plugin: legacy, canReadDiary: read);
  @override
  bool get isSupported => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const bridge = MethodChannel('ezhednevnik_v2/notifications');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final item = memoryItem('a', DateTime(2038))
      .copyWith(remindAt: DateTime(2038, 1, 1, 8));
  final id = stableNotificationId(item.id);
  late _Android service;
  late _Legacy legacy;
  late bool unlocked;
  late List<Map<Object?, Object?>> applied;
  late bool fail;
  String? fixtureOpen;
  Completer<void>? barrier;

  setUp(() {
    fail = false;
    fixtureOpen = 'a';
    unlocked = true;
    barrier = null;
    applied = [];
    legacy = _Legacy();
    service = _Android(legacy, () => unlocked);
    messenger.setMockMethodCallHandler(bridge, (call) async {
      switch (call.method) {
        case 'connectReminders':
          return fixtureOpen;
        case 'pendingReminders':
          if (barrier != null) await barrier!.future;
          return [];
        case 'changeReminders':
          if (fail) throw PlatformException(code: 'busy');
          applied.add((call.arguments as Map).cast<Object?, Object?>());
          return null;
        default:
          throw UnsupportedError(call.method);
      }
    });
  });

  tearDown(() {
    service.dispose();
    messenger.setMockMethodCallHandler(bridge, null);
  });

  test(
      'холодный запуск и две одновременные инициализации открывают запись один раз',
      () async {
    final opened = <String>[];
    service.openedItemIds.listen(opened.add);
    await Future.wait([service.initialize(), service.initialize()]);
    await Future<void>.delayed(Duration.zero);
    expect(opened, ['a']);
    expect(legacy.starts, 1);
  });

  test('до разблокировки не трогает ни одну из очередей', () async {
    unlocked = false;
    await service.reconcile([]);
    await service.reconcileShiftAlarms([]);
    expect(applied, isEmpty);
    expect(legacy.cancelled, isEmpty);
    expect(legacy.starts, 0);
  });

  test(
      'отказ Android не запускает отмену через старый плагин, повтор идемпотентен',
      () async {
    fail = true;
    await expectLater(
        service.reconcile([item]), throwsA(isA<PlatformException>()));
    expect(applied, isEmpty);
    expect(legacy.cancelled, isEmpty);
    fail = false;
    await service.schedule(item);
    await service.reconcile([item]);
    await service.reconcileRecurring([]);
    await service.reconcileShiftAlarms([]);
    expect(legacy.cancelled, isEmpty);
    expect(applied.first['put'], equals(applied[1]['put']));
    expect(applied.map((row) => row['source']), [
      ReminderSource.memory,
      ReminderSource.memory,
      ReminderSource.recurrence,
      'shift_alarm'
    ]);
  });

  test('открывшее приложение уведомление 1.2.x доходит до нужной записи',
      () async {
    final opened = <String>[];
    service.openedItemIds.listen(opened.add);
    legacy.launch = const NotificationAppLaunchDetails(true,
        notificationResponse: NotificationResponse(
          notificationResponseType:
              NotificationResponseType.selectedNotification,
          id: 42,
          payload: '{"source":"memory_reminder","itemId":"legacy"}',
        ));
    fixtureOpen = null;
    await service.initialize();
    await Future<void>.delayed(Duration.zero);
    expect(legacy.cancelled, [42]);
    expect(opened, ['legacy']);
  });

  test('отмена после долгой сверки всегда побеждает старое расписание',
      () async {
    barrier = Completer<void>();
    final first = service.reconcile([item]);
    await Future<void>.delayed(Duration.zero);
    final last = service.cancel(item.id);
    await Future<void>.delayed(Duration.zero);
    expect(applied, isEmpty);
    barrier!.complete();
    await Future.wait([first, last]);
    expect(applied, hasLength(2));
    expect(applied.first['put'], hasLength(1));
    expect(applied.last['remove'], [id]);
  });

  test('блокировка во время чтения отменяет запись устаревшего плана',
      () async {
    barrier = Completer<void>();
    final saved = service.reconcile([item]);
    await Future<void>.delayed(Duration.zero);
    unlocked = false;
    barrier!.complete();
    await saved;
    expect(applied, isEmpty);
    expect(legacy.cancelled, isEmpty);
  });
}
