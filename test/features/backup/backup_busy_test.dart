import 'dart:async';

import 'package:ez_data/ez_data.dart';
import 'package:ezhednevnik_v2/src/app/app.dart';
import 'package:ezhednevnik_v2/src/features/memory_items/state/memory_items_controller.dart';
import 'package:ezhednevnik_v2/src/shared/state/notification_providers.dart';
import '../../support/memory_items_test_support.dart';
import 'package:ezhednevnik_v2/src/features/backup/state/backup_providers.dart';
import 'package:ezhednevnik_v2/src/features/backup/ui/backup_screen.dart';
import 'package:ezhednevnik_v2/src/features/security/security.dart';
import 'package:ezhednevnik_v2/src/features/settings/settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../support/widget_test_harness.dart';

class _Reminders extends FakeReminderScheduler {
  final opened = StreamController<String>.broadcast();
  @override
  Stream<String> get openedItemIds => opened.stream;
}

class _PendingCopy extends Fake implements BackupService {
  final started = Completer<void>();
  final result = Completer<String?>();

  @override
  Future<String?> createStreamingBackupFile(String password,
      {String? temporaryRoot}) {
    started.complete();
    return result.future;
  }
}

void main() {
  useTestEnvironment();
  late _Reminders reminders;
  Future<_PendingCopy> open(WidgetTester tester, {bool direct = false}) async {
    final copy = _PendingCopy();
    reminders = _Reminders();
    addTearDown(reminders.opened.close);
    await tester.pumpWidget(testProviderScope(
      overrides: [
        securityServiceProvider.overrideWithValue(UnlockedSecurityService()),
        backupServiceProvider.overrideWithValue(copy),
        notificationServiceProvider.overrideWithValue(reminders),
        memoryRepositoryProvider.overrideWithValue(FeedMemoryRepository()),
      ],
      child: const EzhednevnikV2App(),
    ));
    await tester.pumpAndSettle();
    await openTab(tester, 'settings');
    if (direct) {
      tester.element(find.byType(SettingsScreen)).go('/settings/backup');
    } else {
      await tester.tap(find.byKey(const ValueKey('settings_backup')));
    }
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сохранить резервную копию'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    return copy;
  }

  testWidgets('ожидание пароля не выглядит как запись архива', (tester) async {
    final copy = await open(tester);
    expect(find.byKey(const ValueKey('backup_password')), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(copy.started.isCompleted, isFalse);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(BackupScreen), findsOneWidget);
    await tester.tap(find.text('Сохранить резервную копию'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('backup_password')), findsOneWidget);
  });

  testWidgets('прямой переход и возврат сначала закрывают только пароль',
      (tester) async {
    final copy = await open(tester, direct: true);
    await pressSystemBack(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('backup_password')), findsNothing);
    expect(find.byType(BackupScreen), findsOneWidget);
    expect(copy.started.isCompleted, isFalse);
    await pressSystemBack(tester);
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets(
      'напоминание ждёт закрытия диалога архива, открывается последняя запись',
      (tester) async {
    await open(tester);
    reminders.opened.add('today-project');
    reminders.opened.add('yesterday-note');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('backup_password')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    final editor = find.byKey(const ValueKey('memory_editor_title'));
    expect(editor, findsOneWidget);
    expect(GoRouterState.of(tester.element(editor)).pathParameters['id'],
        'yesterday-note');
  });

  testWidgets('панели не закрывают ввод пароля', (tester) async {
    final copy = await open(tester);
    for (final key in ['bottom_notes', 'top_accounts']) {
      await tester.tap(find.byKey(ValueKey(key)), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('backup_password')), findsOneWidget,
          reason: key);
    }
    expect(copy.started.isCompleted, isFalse);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await openTab(tester, 'notes');
    expect(find.byKey(const ValueKey('notes_add')), findsOneWidget);
  });

  testWidgets('системная кнопка не закрывает страницу во время записи',
      (tester) async {
    final copy = await open(tester);
    for (final key in ['backup_password', 'backup_password_confirmation']) {
      await tester.enterText(find.byKey(ValueKey(key)), 'test-password');
    }
    await tester.tap(find.byKey(const ValueKey('backup_password_submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(copy.started.isCompleted, isTrue);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await pressSystemBack(tester);
    expect(find.byType(BackupScreen), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    copy.result.completeError(StateError('no space'));
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(BackupScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
