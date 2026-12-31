import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'package:ez_core/ez_core.dart' show SequentialTaskQueue;
import 'package:ez_domain/ez_domain.dart';

import 'reminder_access.dart';
import 'reminder_batch.dart';

const _notificationChannel = MethodChannel('ezhednevnik_v2/notifications');
const _stopAction = 'stop_sound';
const _isFlutterTest = bool.fromEnvironment('FLUTTER_TEST');

class ReminderSoundSelection {
  const ReminderSoundSelection({required this.uri, required this.name});

  final String uri;
  final String name;
}

enum ReminderSoundSource { system, audioFile }

abstract class ReminderScheduler {
  Stream<String> get openedItemIds;

  bool get isSupported;

  Future<void> initialize();

  Future<bool> requestPermissions();

  Future<List<ReminderSoundSelection>> systemSounds();

  Future<ReminderSoundSelection?> selectSound({
    String? currentUri,
    ReminderSoundSource source = ReminderSoundSource.system,
  });

  Future<void> schedule(MemoryItem item);

  Future<void> cancel(String itemId);

  Future<void> reconcile(List<MemoryItem> items);

  Future<void> reconcileRecurring(List<MemoryItem> items);
}

abstract class ShiftAlarmScheduler {
  Future<void> reconcileShiftAlarms(
    List<ShiftSchedule> schedules, {
    bool force = false,
  });
}

class NotificationService
    implements ReminderScheduler, ShiftAlarmScheduler, ReminderAccess {
  NotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    bool Function()? canReadDiary,
    this.onFailure,
  })  : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
        _canReadDiary = canReadDiary ?? _always;

  static bool _always() => true;
  final FlutterLocalNotificationsPlugin _plugin;
  final bool Function() _canReadDiary;
  final void Function(Object, StackTrace)? onFailure;
  final _openedItems = StreamController<String>.broadcast();
  final _changes = SequentialTaskQueue();
  Future<void>? _initialization;
  bool _disposed = false;

  @override
  Stream<String> get openedItemIds => _openedItems.stream;

  @override
  bool get isSupported =>
      !_isFlutterTest &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<void> initialize() async {
    if (!isSupported) return;
    final running = _initialization ??= _initialize();
    try {
      await running;
    } catch (_) {
      if (identical(_initialization, running)) _initialization = null;
      rethrow;
    }
  }

  Future<void> _initialize() async {
    _notificationChannel.setMethodCallHandler((call) async {
      if (call.method == 'openedReminder') _open(call.arguments);
    });
    _open(await _notificationChannel.invokeMethod<String>('connectReminders'));
    // Android переносит старое расписание до PIN. Плагин обслуживает
    // нажатия на уже показанные старые уведомления и запросы разрешений.
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: _handleResponse,
      onDidReceiveBackgroundNotificationResponse:
          notificationResponseBackground,
    );
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp == true &&
        details?.notificationResponse != null) {
      await _handleResponse(details!.notificationResponse!);
    }
  }

  void _open(Object? id) {
    if (!_disposed && id is String && id.isNotEmpty) _openedItems.add(id);
  }

  @override
  Future<bool> requestPermissions() async {
    if (!isSupported) return false;
    try {
      await initialize();
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android == null ||
          await android.requestNotificationsPermission() != true) {
        return false;
      }
      if (await android.requestExactAlarmsPermission() != true) return false;
      final status = await check();
      return status.notifications && status.exact;
    } catch (error, stack) {
      onFailure?.call(error, stack);
      return false;
    }
  }

  @override
  Future<ReminderStatus> check() async {
    await initialize();
    await _changes.idle;
    final raw = await _notificationChannel
        .invokeMapMethod<String, Object?>('checkReminders');
    if (raw == null) throw StateError('Missing reminder status');
    return ReminderStatus.fromMap(raw);
  }

  @override
  Future<bool> openSetting(ReminderSetting setting, {String? channel}) async {
    return await _notificationChannel
            .invokeMethod<bool>('openReminderSetting', {
          'setting': setting.name,
          'channel': channel,
        }) ??
        false;
  }

  @override
  Future<void> refresh() async {
    if (!isSupported || _disposed) return;
    try {
      await initialize();
      await _notificationChannel.invokeMethod<void>('refreshReminders');
    } catch (error, stack) {
      onFailure?.call(error, stack);
    }
  }

  @override
  Future<List<ReminderSoundSelection>> systemSounds() async {
    if (!isSupported) return const [];
    final result = await _notificationChannel.invokeListMethod<Object?>(
      'listSystemAlarmSounds',
    );
    return [
      for (final entry in result ?? const [])
        if (entry is Map)
          ReminderSoundSelection(
            uri: entry['uri'] as String,
            name: entry['name'] as String? ?? 'Системный звук',
          ),
    ];
  }

  @override
  Future<ReminderSoundSelection?> selectSound({
    String? currentUri,
    ReminderSoundSource source = ReminderSoundSource.system,
  }) async {
    if (!isSupported) {
      return null;
    }
    final result = await _notificationChannel.invokeMapMethod<String, Object?>(
      source == ReminderSoundSource.audioFile
          ? 'selectReminderAudioFile'
          : 'selectReminderSound',
      {'currentUri': currentUri},
    );
    final uri = result?['uri'] as String?;
    if (uri == null || uri.isEmpty) {
      return null;
    }
    return ReminderSoundSelection(
      uri: uri,
      name: result?['name'] as String? ?? 'Системный звук',
    );
  }

  @override
  Future<void> schedule(MemoryItem item) => _write(() async {
        await _apply(ReminderBatch.change(item));
      });

  @override
  Future<void> cancel(String itemId) => _write(() async {
        final batch = ReminderBatch(ReminderSource.memory)
          ..remove.add(stableNotificationId(itemId));
        await _apply(batch);
      });

  @override
  Future<void> reconcile(List<MemoryItem> items) =>
      _reconcileSource(items, ReminderSource.memory);

  @override
  Future<void> reconcileRecurring(List<MemoryItem> items) =>
      _reconcileSource(items, ReminderSource.recurrence);

  Future<void> _reconcileSource(List<MemoryItem> items, String source) =>
      _write(() async {
        final now = DateTime.now();
        final pending = await _pending(source);
        await _apply(ReminderBatch.memories(source, items, pending, now: now));
      });

  @override
  Future<void> reconcileShiftAlarms(List<ShiftSchedule> schedules,
          {bool force = false}) =>
      _write(() async {
        final now = DateTime.now();
        final pending = await _pending(ReminderBatch.shifts);
        await _apply(
            ReminderBatch.duties(schedules, pending, now: now, force: force));
      });

  /// Очередь охватывает и чтение, и запись. При блокировке дневника нельзя
  /// принять пустое незашифрованное хранилище за команду удалить звонки.
  Future<void> _write(Future<void> Function() change) {
    if (!isSupported || _disposed || !_canReadDiary()) return Future.value();
    return _changes.add(() async {
      try {
        await initialize();
        if (!_disposed && _canReadDiary()) await change();
      } catch (error, stack) {
        onFailure?.call(error, stack);
        rethrow;
      }
    });
  }

  Future<List<PendingReminder>> _pending(String source) async {
    final rows = await _notificationChannel.invokeListMethod<Object?>(
        'pendingReminders', source);
    if (rows == null) throw StateError('Missing reminder queue');
    return rows.map((raw) {
      final row = raw as Map;
      return PendingReminder(
        source: source,
        notificationId: row['id'] as int,
        fingerprint: row['fingerprint'] as int,
        triggered: row['triggered'] == true,
        legacyAt: row['legacyAt'] as int?,
      );
    }).toList();
  }

  Future<void> _apply(ReminderBatch batch) async {
    if (_disposed || !_canReadDiary()) return;
    await _notificationChannel.invokeMethod<void>(
        'changeReminders', batch.toMap());
  }

  Future<void> _handleResponse(NotificationResponse response) async {
    if (response.id != null) await _plugin.cancel(id: response.id!);
    if (response.actionId != _stopAction) {
      _open(decodeReminderPayload(response.payload)?['itemId']);
    }
  }

  void dispose() {
    _disposed = true;
    if (isSupported && _initialization != null) {
      _notificationChannel.setMethodCallHandler(null);
    }
    _openedItems.close();
  }
}

class NoopShiftAlarmScheduler implements ShiftAlarmScheduler {
  const NoopShiftAlarmScheduler();

  @override
  Future<void> reconcileShiftAlarms(
    List<ShiftSchedule> schedules, {
    bool force = false,
  }) async {}
}

Map<String, Object?>? decodeReminderPayload(String? payload) {
  if (payload == null || payload.isEmpty) {
    return null;
  }
  try {
    return (jsonDecode(payload) as Map).cast<String, Object?>();
  } catch (_) {
    return null;
  }
}

@pragma('vm:entry-point')
Future<void> notificationResponseBackground(
  NotificationResponse response,
) async {
  final id = response.id;
  if (id != null) {
    await FlutterLocalNotificationsPlugin().cancel(id: id);
  }
}
