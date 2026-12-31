import 'package:ez_core/ez_core.dart';
import 'package:ez_data/ez_data.dart';
import 'package:ezhednevnik_v2/src/features/settings/settings.dart';
import 'package:ezhednevnik_v2/src/features/settings/ui/widgets/calendar_settings_section.dart';
import 'package:ezhednevnik_v2/src/shared/state/clock_provider.dart';
import 'package:ezhednevnik_v2/src/shared/state/notification_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/widget_test_harness.dart';

final _now = DateTime(2026, 12, 31, 22);

class _Device implements ReminderAccess {
  bool failing = false;
  bool opens = true;
  bool restricted = false;
  bool empty = false;
  int count = 0;
  final opened = <(ReminderSetting, String?)>[];

  @override
  Future<void> refresh() async {}

  @override
  Future<bool> openSetting(ReminderSetting setting, {String? channel}) async {
    opened.add((setting, channel));
    return opens;
  }

  @override
  Future<ReminderStatus> check() async {
    count++;
    if (failing) throw StateError('test only');
    return ReminderStatus.fromMap({
      'notifications': !restricted,
      'exact': !restricted,
      'volume': restricted ? 0 : 85,
      'doNotDisturb': restricted,
      'batteryRestricted': restricted,
      'autoStart': restricted,
      'fallback': restricted,
      if (restricted) ...{
        'unavailableTitle': 'Встреча с\nклиентом',
        'unavailableAt': DateTime(2027, 1, 1, 7, 15).millisecondsSinceEpoch,
        'unavailableEntry': 'test/1',
      },
      'missingDefault': restricted,
      'count': empty ? 0 : 2,
      if (restricted) 'lastMissed': _now.millisecondsSinceEpoch,
      'channel': restricted ? 'known' : null,
      if (!empty)
        'nextAlarm': DateTime(2027, 1, 1, 7, 15).millisecondsSinceEpoch,
      if (!empty)
        'nextReminder': DateTime(2026, 12, 31, 23, 5).millisecondsSinceEpoch,
    });
  }
}

Future<void> _show(
  WidgetTester tester,
  _Device? access, {
  bool english = false,
  bool narrow = false,
  bool menu = false,
  bool dark = false,
}) async {
  tester.view.physicalSize = Size(narrow ? 320 : 440, 830);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(testProviderScope(
    overrides: [
      reminderAccessProvider.overrideWithValue(access),
      minuteProvider.overrideWithValue(_now),
    ],
    child: MaterialApp(
      locale: Locale(english ? 'en' : 'ru'),
      supportedLocales: AppStrings.supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: dark ? ThemeData.dark() : ThemeData.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(narrow ? 2 : 1)),
        child: child!,
      ),
      home: menu
          ? const Scaffold(
              body: SingleChildScrollView(child: CalendarSettingsSection()))
          : const ReminderSettingsScreen(),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  useTestEnvironment();

  testWidgets('настройки телефона доступны только при поддержке',
      (tester) async {
    await _show(tester, null, menu: true);
    expect(find.text('Будильники и напоминания'), findsNothing);
    await _show(tester, _Device(), menu: true);
    expect(find.text('Будильники и напоминания'), findsOneWidget);
  });

  testWidgets('ближайшие события идут по времени на границе года',
      (tester) async {
    final device = _Device();
    await _show(tester, device);
    expect(find.text('Сегодня'), findsOneWidget);
    expect(find.text('Завтра'), findsOneWidget);
    expect(tester.getTopLeft(find.text('23:05')).dy,
        lessThan(tester.getTopLeft(find.text('07:15')).dy));
    expect(find.text('85%'), findsOneWidget);
    expect(find.text('Автозапуск'), findsNothing);
    await tester.tap(find.text('Точные будильники'));
    await tester.pumpAndSettle();
    expect(device.opened, [(ReminderSetting.exact, null)]);
    device.restricted = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Телефон блокирует сигналы'), findsOneWidget);
    expect(find.text('Мелодия недоступна'), findsOneWidget);
    expect(find.textContaining('Встреча с клиентом · '), findsOneWidget);
    expect(find.text('Пропущенный сигнал'), findsOneWidget);
    await tester.ensureVisible(find.text('Звук уведомлений'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Звук уведомлений'));
    await tester.pumpAndSettle();
    expect(device.opened.last, (ReminderSetting.channels, 'known'));
  });

  testWidgets('при ошибке есть повтор, при отказе Android — подсказка',
      (tester) async {
    final device = _Device()..failing = true;
    await _show(tester, device);
    expect(find.text('Не удалось проверить расписание'), findsOneWidget);
    expect(device.count, 1);
    device
      ..failing = false
      ..empty = true
      ..opens = false;
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();
    expect(find.text('Событий пока нет'), findsOneWidget);
    expect(device.count, 2);
    await tester.tap(find.text('Уведомления'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Не удалось открыть настройки Android'),
        findsOneWidget);
  });

  for (final english in [false, true]) {
    testWidgets('320 точек, масштаб 2, все ограничения, en=$english',
        (tester) async {
      await _show(tester, _Device()..restricted = true,
          narrow: true, english: english, dark: english);
      expect(find.text(english ? 'Autostart' : 'Автозапуск'), findsOneWidget);
      expect(find.text('07:15'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester
          .ensureVisible(find.text(english ? 'Autostart' : 'Автозапуск'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
