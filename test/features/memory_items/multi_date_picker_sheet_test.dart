import 'dart:ui' show SemanticsAction;

import 'package:ezhednevnik_v2/src/features/memory_items/ui/widgets/multi_date_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/widget_test_harness.dart';

void main() {
  useTestEnvironment();
  final source = DateTime(2026, 8, 12, 16, 30);
  Future<void> open(
    WidgetTester tester,
    Size size, {
    double scale = 1,
    String language = 'ru',
    ValueChanged<List<DateTime>?>? onResult,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(MaterialApp(
      locale: Locale(language),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('ru'), Locale('en')],
      home: Scaffold(
        body: Builder(
            builder: (context) => TextButton(
                  onPressed: () async {
                    List<DateTime>? selected;
                    final result = await showModalBottomSheet<int>(
                      context: context,
                      isScrollControlled: true,
                      showDragHandle: true,
                      builder: (_) => MultiDatePickerSheet(
                        sourceDate: source,
                        save: (dates) async {
                          selected = dates;
                          return dates.length;
                        },
                      ),
                    );
                    expect(result, selected?.length);
                    onResult?.call(selected);
                  },
                  child: const Text('Open'),
                )),
      ),
    ));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets('Исходный день не увеличивает количество копий', (tester) async {
    await open(tester, const Size(390, 820));
    await tester.tap(find.text('12'));
    await tester.pumpAndSettle();
    expect(find.text('Создать копии (0)'), findsOneWidget);
    expect(
        tester
            .widget<ButtonStyleButton>(find.bySubtype<FilledButton>())
            .onPressed,
        isNull);
    expect(
        tester
            .getSemantics(find.text('12'))
            .getSemanticsData()
            .hasAction(SemanticsAction.tap),
        isFalse);
    expect(tester.takeException(), isNull);
  });

  for (final (size, scale, lang) in [
    (const Size(640, 320), 1.0, 'ru'),
    (const Size(320, 568), 2.0, 'ru'),
    (const Size(360, 600), 1.6, 'en'),
    (const Size(1024, 560), 1.3, 'en'),
  ]) {
    testWidgets('Последняя неделя доступна на $size, $scale, $lang',
        (tester) async {
      List<DateTime>? copies;
      await open(tester, size,
          scale: scale, language: lang, onResult: (v) => copies = v);
      expect(tester.takeException(), isNull);
      final last = find.text('31');
      for (var i = 0; i < 6 && last.hitTestable().evaluate().isEmpty; i++) {
        await tester.dragFrom(Offset(size.width / 2, size.height * .68),
            Offset(0, -size.height * .32));
        await tester.pumpAndSettle();
      }
      expect(last.hitTestable(), findsOneWidget);
      await tester.tap(last);
      await tester.pumpAndSettle();
      await tester.tap(find.bySubtype<FilledButton>().hitTestable());
      await tester.pumpAndSettle();
      expect(copies, [DateTime(2026, 8, 31)]);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Выбор между месяцами, отмена и ввод с клавиатуры',
      (tester) async {
    List<DateTime>? copies;
    await open(tester, const Size(390, 820), onResult: (v) => copies = v);
    Future<void> tap(Finder f) async {
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tap(find.byTooltip('Следующий месяц'));
    await tap(find.text('12'));
    await tap(find.byTooltip('Предыдущий месяц'));
    await tap(find.text('14'));
    await tap(find.text('14'));
    final date = find.text('13');
    Focus.of(tester.element(date)).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await tap(find.text('Создать копии (2)'));
    expect(copies, [DateTime(2026, 8, 13), DateTime(2026, 9, 12)]);
    expect(tester.takeException(), isNull);
  });
}
