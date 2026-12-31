import 'package:ez_design/ez_design.dart';
import 'package:ezhednevnik_v2/src/features/converter/converter.dart';
import 'package:ezhednevnik_v2/src/features/converter/state/converter_controller.dart';
import 'package:ezhednevnik_v2/src/shared/ui/device_key.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/widget_test_harness.dart';

void main() {
  useTestEnvironment();

  Future<ConverterController> openConverter(
    WidgetTester tester, {
    ThemeData? theme,
  }) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(420, 900));
    await tester.pumpWidget(
      testProviderScope(
        child: MaterialApp(theme: theme, home: const ConverterScreen()),
      ),
    );
    await tester.pumpAndSettle();
    // Выбор единиц мышью — это выпадающий список поверх экрана; здесь важен
    // ответ конвертера, а не путь до него, поэтому пару задаёт контроллер.
    return ProviderScope.containerOf(
      tester.element(find.byType(ConverterScreen)),
    ).read(converterControllerProvider.notifier);
  }

  String shown(WidgetTester tester, ConverterSide side) => tester
      .widget<SegmentText>(find.byKey(ValueKey('converter_value_${side.name}')))
      .text;

  Future<void> press(WidgetTester tester, List<String> keys) async {
    for (final key in keys) {
      await tester.tap(find.widgetWithText(DeviceKey, key));
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  testWidgets('клавиши набирают число, ответ светится во второй строке',
      (tester) async {
    await openConverter(tester);
    expect(shown(tester, ConverterSide.left), '1');
    expect(shown(tester, ConverterSide.right), '100');

    await press(tester, ['2', ',', '5']);
    expect(shown(tester, ConverterSide.left), '2.5');
    expect(shown(tester, ConverterSide.right), '250');
  });

  testWidgets('считать можно с любой строки', (tester) async {
    await openConverter(tester);
    await tester.tap(find.byKey(const ValueKey('converter_value_right')));
    await tester.pumpAndSettle();
    expect(shown(tester, ConverterSide.right), '100');

    await press(tester, ['2', '5', '0']);
    expect(shown(tester, ConverterSide.right), '250');
    expect(shown(tester, ConverterSide.left), '2.5');
  });

  testWidgets('клавиша обмена меняет строки местами', (tester) async {
    await openConverter(tester);
    await tester.tap(find.byKey(const ValueKey('converter_swap')));
    await tester.pumpAndSettle();

    // Величина та же: сантиметр сверху, метр снизу, число ушло со своей
    // единицей.
    expect(shown(tester, ConverterSide.left), '100');
    expect(shown(tester, ConverterSide.right), '1');
  });

  testWidgets('единицу и величину выбирают клавишами', (tester) async {
    await openConverter(tester);
    await tester.tap(find.byKey(const ValueKey('converter_unit_right')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('option_mm')));
    await tester.pumpAndSettle();
    expect(shown(tester, ConverterSide.right), '1000');

    await tester.tap(find.byKey(const ValueKey('converter_category')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('option_UnitCategory.temperature')),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(DeviceKey, '±'), findsOneWidget);
  });

  testWidgets('метр читается дюймовой дробью', (tester) async {
    final controller = await openConverter(tester);
    controller.setUnit(ConverterSide.right, 'inch_fraction');
    await tester.pumpAndSettle();

    // Метр — это не ровно 39 3/8″, и знак «≈» об этом говорит.
    expect(shown(tester, ConverterSide.right), '≈39 3/8″');
  });

  testWidgets('дробь с фитинга набирается чертой', (tester) async {
    final controller = await openConverter(tester);
    controller.setUnit(ConverterSide.left, 'inch_fraction');
    controller.setUnit(ConverterSide.right, 'mm');
    await tester.pumpAndSettle();
    await press(tester, ['3', '/', '4']);

    expect(shown(tester, ConverterSide.right), '19.05');
  });

  testWidgets('с клавиатуры компьютера набирают то же самое', (tester) async {
    await openConverter(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit7, character: '7');
    await tester.pump();
    expect(shown(tester, ConverterSide.left), '7');
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();
    expect(shown(tester, ConverterSide.left), '0');
  });

  testWidgets('недописанная дробь не сохраняется', (tester) async {
    final controller = await openConverter(tester);
    controller.setUnit(ConverterSide.left, 'inch_fraction');
    await tester.pumpAndSettle();
    await press(tester, ['3', '/']);
    expect(shown(tester, ConverterSide.right), isEmpty);

    await tester.tap(find.byKey(const ValueKey('converter_saved')));
    await tester.pumpAndSettle();
    final save = tester.widget<FilledButton>(
      find.byKey(const ValueKey('converter_save')),
    );
    expect(save.onPressed, isNull);
  });
}
