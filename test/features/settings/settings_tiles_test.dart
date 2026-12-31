import 'package:ezhednevnik_v2/src/app/app.dart';
import 'package:ezhednevnik_v2/src/features/security/security.dart';
import 'package:ezhednevnik_v2/src/shared/ui/rows/settings_switch_row.dart';
import 'package:ezhednevnik_v2/src/shared/ui/rows/settings_toggle.dart';
import 'package:ezhednevnik_v2/src/features/settings/settings.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/widget_test_harness.dart';

void main() {
  useTestEnvironment();

  Future<void> open(WidgetTester tester, Size size, [double scale = 1]) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(testProviderScope(
      overrides: [
        securityServiceProvider.overrideWithValue(UnlockedSecurityService()),
      ],
      child: MediaQuery(
        data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
        child: const EzhednevnikV2App(),
      ),
    ));
    await tester.pumpAndSettle();
    await openTab(tester, 'settings');
  }

  for (final label in ['Архив памяти', 'Графики смен']) {
    testWidgets('колесо, мышь и возврат к той же строке — $label',
        (tester) async {
      await open(tester, const Size(405, 670));
      final row = find.text(label);
      final viewport = find.descendant(
          of: find.byType(SettingsScreen),
          matching: find.byType(CustomScrollView));
      final cursor = tester.getCenter(viewport);
      final mouse = TestPointer(9, PointerDeviceKind.mouse);
      void send(PointerEvent event) => tester.binding.handlePointerEvent(event);
      send(mouse.addPointer(location: cursor));
      send(mouse.hover(cursor));
      await tester.pump();
      final before = tester.getCenter(row).dy;
      for (var i = 0; i < 8 && tester.getCenter(row).dy > cursor.dy + 80; i++) {
        send(mouse.scroll(const Offset(0, 102)));
        await tester.pump();
      }
      final point = tester.getCenter(row);
      expect(point.dy, lessThan(before));
      expect(row.hitTestable(), findsOneWidget);
      Future<void> click(Offset where) async {
        send(mouse.hover(where));
        await tester.pump(const Duration(milliseconds: 16));
        send(mouse.down(where));
        await tester.pump(const Duration(milliseconds: 70));
        send(mouse.up());
        await tester.pumpAndSettle();
      }

      await click(point);
      final back = find.byKey(const ValueKey('app_back'));
      expect(back, findsOneWidget);
      expect(find.byType(SettingsScreen), findsNothing);
      await click(tester.getCenter(back));
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(tester.getCenter(row).dy, closeTo(point.dy, 1));
      await click(point);
      expect(find.byType(SettingsScreen), findsNothing);
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(tester.getCenter(row).dy, closeTo(point.dy, 1));
      send(mouse.removePointer());
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('без даты экспорта не отрицает наличие копий прежних версий',
      (tester) async {
    await open(tester, const Size(360, 820));
    expect(find.text('Резервной копии ещё нет'), findsNothing);
    expect(find.text('ещё не делали'), findsNothing);
    expect(find.text('Создайте резервную копию'), findsOneWidget);
    expect(find.text('создать'), findsOneWidget);
  });

  testWidgets('после экспорта показывает давность сохранения', (tester) async {
    SharedPreferences.setMockInitialValues({
      'last_backup_v1': DateTime.now()
          .subtract(const Duration(days: 2, hours: 1))
          .toIso8601String(),
    });
    await open(tester, const Size(360, 820));
    expect(find.text('2 дня назад'), findsOneWidget);
    expect(find.text('Создайте резервную копию'), findsNothing);
  });

  for (final width in [320.0, 360.0, 600.0, 840.0]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets(
          'строки ничего не обрезают на ширине $width при шрифте $scale',
          (tester) async {
        await open(tester, Size(width, 900), scale);
        expect(find.text('Шрифт записей'), findsOneWidget);
        expect(find.text('Тёмная'), findsOneWidget);
        expect(find.text('Светлая'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('нажатие на всю строку переключает настройку', (tester) async {
    await open(tester, const Size(411, 900));
    final toggle = find.descendant(
      of: find.ancestor(
        of: find.text('Подсказки'),
        matching: find.byType(SettingsSwitchRow),
      ),
      matching: find.byType(SettingsToggle),
    );
    final before = tester.widget<SettingsToggle>(toggle).value;

    await tester.tap(find.text('Подсказки'));
    await tester.pumpAndSettle();

    expect(tester.widget<SettingsToggle>(toggle).value, !before);
  });

  testWidgets('международные дни не нажимаются, пока выключены праздники',
      (tester) async {
    await open(tester, const Size(411, 900));
    await tester.tap(find.text('Праздники'));
    await tester.pumpAndSettle();

    final opacity = tester.widget<Opacity>(
      find
          .ancestor(
            of: find.text('Международные дни'),
            matching: find.byType(Opacity),
          )
          .first,
    );
    expect(opacity.opacity, lessThan(1));
  });

  testWidgets('нажатие на строку языка меняет язык', (tester) async {
    await open(tester, const Size(411, 900));
    expect(find.text('Язык'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('settings_language')));
    await tester.pumpAndSettle();

    expect(find.text('Language'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
