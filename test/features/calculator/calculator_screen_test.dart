import 'package:ezhednevnik_v2/src/app/app.dart';
import 'package:ezhednevnik_v2/src/app/theme/app_theme_controller.dart';
import 'package:ezhednevnik_v2/src/shared/ui/device_key.dart';
import 'package:ezhednevnik_v2/src/features/calculator/ui/widgets/calculator_keyboard.dart';
import 'package:ezhednevnik_v2/src/features/calculator/ui/widgets/calculator_mode_bar.dart';
import 'package:ezhednevnik_v2/src/features/memory_items/state/memory_items_controller.dart';
import 'package:ezhednevnik_v2/src/features/security/state/security_provider.dart';
import 'package:ezhednevnik_v2/src/features/shift_schedules/state/shift_schedules_controller.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/widget_test_harness.dart';

void main() {
  useTestEnvironment();

  testWidgets('calculator supports keyboard and cursor insertion',
      (tester) async {
    await _openCalculator(tester, const Size(360, 800));
    final expression = find.byKey(const ValueKey('calculator_expression'));

    await tester.enterText(expression, '0.1+0.2');
    await tester.pump();
    expect(_result(tester), '0.3');

    final field = tester.widget<TextField>(expression);
    field.controller!.selection = const TextSelection.collapsed(offset: 1);
    await tester.tap(find.text('9').last);
    await tester.pump();
    expect(field.controller!.text, '09.1+0.2');

    await tester.enterText(expression, '158+26−946+50');
    await tester.pump();
    expect(_result(tester), '−712');
  });

  testWidgets(
      'табло светит ноль, пока ничего не набрано, и слова вместо ошибки',
      (tester) async {
    await _openCalculator(tester, const Size(360, 800));
    expect(_result(tester), '0');

    final expression = find.byKey(const ValueKey('calculator_expression'));
    await tester.enterText(expression, '2+');
    await tester.pump();
    expect(_result(tester), isEmpty);

    await tester.enterText(expression, '1/0');
    await tester.pump();
    expect(find.text('Деление на ноль'), findsOneWidget);
  });

  testWidgets('memory keys light up only when they have work to do',
      (tester) async {
    await _openCalculator(tester, const Size(360, 800));
    List<String> lit() => [
          for (final label in const ['MC', 'MR', 'M+', 'M-', 'MS'])
            if (tester
                    .widget<DeviceKey>(find.widgetWithText(DeviceKey, label))
                    .onPressed !=
                null)
              label,
        ];
    expect(lit(), isEmpty);

    await tester.enterText(
      find.byKey(const ValueKey('calculator_expression')),
      '2+3',
    );
    await tester.pump();
    expect(lit(), ['M+', 'M-', 'MS']);

    await tester.tap(find.text('MS'));
    await tester.pump();
    expect(lit(), ['MC', 'MR', 'M+', 'M-', 'MS']);
  });

  testWidgets('scientific toggles change labels without growing the grid',
      (tester) async {
    await _openCalculator(tester, const Size(360, 800));
    await _selectScientific(tester);

    expect(_gridKeys(), findsNWidgets(40));
    expect(find.text('DEG'), findsOneWidget);
    expect(find.text('sin'), findsOneWidget);
    await tester.tap(find.text('2nd'));
    await tester.pump();
    expect(_gridKeys(), findsNWidgets(40));
    expect(find.text('sin⁻¹'), findsOneWidget);
    expect(find.text('2ˣ'), findsOneWidget);
    await tester.tap(find.text('Hyp'));
    await tester.pump();
    expect(find.text('sinh⁻¹'), findsOneWidget);
  });

  testWidgets('keys fill the phone height without scrolling', (tester) async {
    await _openCalculator(tester, const Size(320, 800));
    final standardHeight = tester.getSize(_gridKeys().first).height;
    expect(
      tester.getSize(_gridKeys().first).width,
      closeTo(70, 0.1),
    );
    expect(standardHeight, greaterThan(64));
    expect(find.byType(SingleChildScrollView), findsNothing);

    await _selectScientific(tester);
    expect(
      tester.getSize(_gridKeys().first).width,
      closeTo(54.4, 0.1),
    );
    expect(tester.getSize(_gridKeys().first).height, lessThan(standardHeight));
  });

  testWidgets('compact display aligns with grid and has no F-E button',
      (tester) async {
    await _openCalculator(tester, const Size(360, 800));
    final display =
        tester.getRect(find.byKey(const ValueKey('calculator_display')));
    final grid = tester.getRect(find.byType(CalculatorKeyboard));
    final mode = tester.getRect(find.byType(CalculatorModeBar));
    final toolbar = tester.getRect(find.byType(AppToolBar));
    final expression = tester.getRect(
      find.byKey(const ValueKey('calculator_expression')),
    );
    final result = tester.getRect(
      find.byKey(const ValueKey('calculator_result')),
    );
    final copy = tester.getRect(find.byTooltip('Копировать результат'));

    expect(mode.top - toolbar.bottom, closeTo(2, 0.1));
    expect(display.left, closeTo(grid.left, 0.1));
    expect(display.right, closeTo(grid.right, 0.1));
    expect(expression.bottom, lessThanOrEqualTo(result.top));
    expect(result.height, greaterThan(expression.height));
    expect(copy.top, greaterThan(display.bottom));
    expect(copy.height, greaterThanOrEqualTo(44));
    expect(find.text('F-E'), findsNothing);
    expect(find.byType(SingleChildScrollView), findsNothing);
  });

  testWidgets('key height adapts to available phone height', (tester) async {
    await _openCalculator(tester, const Size(360, 720));
    final shortHeight = tester.getSize(_gridKeys().first).height;

    await tester.binding.setSurfaceSize(const Size(360, 840));
    await tester.pumpAndSettle();
    final tallHeight = tester.getSize(_gridKeys().first).height;

    expect(tallHeight, greaterThan(shortHeight));
  });

  testWidgets('calculator keys are raised and move down while pressed',
      (tester) async {
    await _openCalculator(tester, const Size(360, 800));
    final key = _gridKeys().first;
    final cap = find.descendant(of: key, matching: find.byType(Keycap));
    double labelTop() => tester
        .getTopLeft(find.descendant(of: cap, matching: find.byType(Text)).first)
        .dy;
    final raised = labelTop();

    final gesture = await tester.startGesture(tester.getCenter(key));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(labelTop() - raised, closeTo(Keycap.depth, 0.1));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(labelTop(), closeTo(raised, 0.1));
  });

  testWidgets('only actions and equals carry the accent', (tester) async {
    await _openCalculator(tester, const Size(360, 800));

    DeviceKeyRole roleOf(String label) => tester
        .widgetList<DeviceKey>(find.byType(DeviceKey))
        .firstWhere((key) => key.label == label)
        .role;

    for (final command in ['MC', 'MR', 'M+', 'M-', 'MS']) {
      expect(roleOf(command), DeviceKeyRole.memory);
    }
    for (final action in ['÷', '×', '−', '+']) {
      expect(roleOf(action), DeviceKeyRole.operation);
    }
    expect(roleOf('='), DeviceKeyRole.result);
    expect(roleOf('C'), DeviceKeyRole.clear);
    for (final digit in ['7', '0', ',']) {
      expect(roleOf(digit), DeviceKeyRole.digit);
    }
    for (final quiet in ['CE', '%', '√']) {
      expect(roleOf(quiet), DeviceKeyRole.service);
    }
  });

  testWidgets('clear entry takes the comma with the number', (tester) async {
    await _openCalculator(tester, const Size(360, 800));
    final expression = find.byKey(const ValueKey('calculator_expression'));
    final field = tester.widget<TextField>(expression);

    for (final key in ['8', '+', '1', '2', ',', '5']) {
      await tester.tap(find.text(key).last);
      await tester.pump();
    }
    expect(field.controller!.text, '8+12,5');

    await tester.tap(find.text('CE'));
    await tester.pump();
    expect(field.controller!.text, '8+');
  });

  testWidgets('the exponent key writes an order, not Euler', (tester) async {
    await _openCalculator(tester, const Size(360, 800));
    await _selectScientific(tester);
    final field = tester.widget<TextField>(
      find.byKey(const ValueKey('calculator_expression')),
    );

    await tester.tap(find.text('Exp'));
    await tester.pump();
    expect(field.controller!.text, '0E');
    await tester.tap(find.text('3'));
    await tester.pump();
    expect(find.text('0'), findsWidgets);

    await tester.tap(find.text('C'));
    await tester.pump();
    for (final key in ['2', 'Exp', '3']) {
      await tester.tap(find.text(key).last);
      await tester.pump();
    }
    expect(field.controller!.text, '2E3');
    expect(_result(tester), '2000');
  });

  testWidgets('the constant e has its own key', (tester) async {
    await _openCalculator(tester, const Size(360, 800));
    await _selectScientific(tester);

    await tester.tap(find.text('e'));
    await tester.pump();
    expect(_result(tester), '2.71828182845905');
  });

  testWidgets('wide scientific layout keeps the action column whole',
      (tester) async {
    await _openCalculator(tester, const Size(960, 540));
    await _selectScientific(tester);

    expect(_gridKeys(), findsNWidgets(40));
    final actions = [
      for (final label in ['÷', '×', '−', '+', '='])
        tester.getCenter(find.text(label).last),
    ];
    for (final action in actions) {
      expect(action.dx, closeTo(actions.first.dx, 0.1));
    }
    for (var i = 1; i < actions.length; i++) {
      expect(actions[i].dy, greaterThan(actions[i - 1].dy));
    }
    // Столбец действий стоит у правого края, а `C` — над цифрами, а не
    // посреди клавиатуры.
    expect(actions.first.dx, greaterThan(tester.getCenter(find.text('7')).dx));
    expect(tester.getCenter(find.text('C')).dy,
        lessThan(tester.getCenter(find.text('7')).dy));
    expect(tester.getCenter(find.text('C')).dx,
        greaterThan(tester.getCenter(find.text('sin')).dx));
  });

  testWidgets('a tall tablet keeps the five-column layout', (tester) async {
    await _openCalculator(tester, const Size(800, 1280));
    await _selectScientific(tester);

    final grid = tester.widget<CalculatorKeyboard>(
      find.byType(CalculatorKeyboard),
    );
    expect(grid.layout.columns, 5);
    // Клавиша не вытягивается в плашку, даже когда высоты вдоволь.
    final size = tester.getSize(_gridKeys().first);
    expect(size.height, lessThanOrEqualTo(size.width * 1.25 + 0.1));
  });

  testWidgets('a wide tablet switches to the eight-column layout',
      (tester) async {
    await _openCalculator(tester, const Size(1280, 800));
    await _selectScientific(tester);

    expect(
      tester
          .widget<CalculatorKeyboard>(find.byType(CalculatorKeyboard))
          .layout
          .columns,
      8,
    );
  });

  testWidgets('second function never shows the same label twice',
      (tester) async {
    await _openCalculator(tester, const Size(360, 800));
    await _selectScientific(tester);
    await tester.tap(find.text('2nd'));
    await tester.pump();

    final labels = _gridKeys()
        .evaluate()
        .map((element) => (element.widget as DeviceKey).label)
        .toList();
    expect(labels.toSet().length, labels.length);
    expect(find.text('eˣ'), findsOneWidget);
    expect(find.text('e'), findsOneWidget);
  });

  for (final width in [320.0, 360.0, 600.0, 840.0]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('calculator has no overflow at ${width}px and ${scale}x',
          (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _openCalculator(tester, Size(width, 720));
        await _selectScientific(tester);
        expect(tester.takeException(), isNull);
      });
    }
  }
}

String _result(WidgetTester tester) => tester
    .widget<SegmentText>(find.byKey(const ValueKey('calculator_result')))
    .text;

Future<void> _selectScientific(WidgetTester tester) async {
  final mode = tester.getRect(find.byKey(const ValueKey('calculator_mode')));
  await tester.tapAt(Offset(mode.left + mode.width * 0.75, mode.center.dy));
  await tester.pump();
}

Future<void> _openCalculator(
  WidgetTester tester,
  Size size, {
  AppThemeStyle? style,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    testProviderScope(
      overrides: [
        securityServiceProvider.overrideWithValue(UnlockedSecurityService()),
        memoryRepositoryProvider.overrideWithValue(EmptyMemoryRepository()),
        shiftScheduleRepositoryProvider.overrideWithValue(
          FakeShiftScheduleRepository(),
        ),
        if (style != null)
          appThemeControllerProvider.overrideWithBuild((_, __) => style),
      ],
      child: const EzhednevnikV2App(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('top_calculator')));
  await tester.pumpAndSettle();
}

/// Клавиши самой клавиатуры, без строки памяти: она сделана теми же
/// клавишами, и поиск по типу иначе цепляет её первой.
Finder _gridKeys() => find.descendant(
      of: find.byType(CalculatorKeyboard),
      matching: find.byType(DeviceKey),
    );
