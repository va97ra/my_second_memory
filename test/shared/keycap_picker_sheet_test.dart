import 'package:ez_design/ez_design.dart';
import 'package:ezhednevnik_v2/src/shared/ui/keycap_picker_sheet.dart';
import 'package:ezhednevnik_v2/src/shared/ui/keycap_select.dart';
import 'package:ezhednevnik_v2/src/shared/ui/keycap_tile.dart';
import 'package:ezhednevnik_v2/src/shared/ui/rows/choice_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/widget_test_harness.dart';

/// Меню и выбор — листы с клавишами: выбранная нажата, ничего не обрезано.
void main() {
  useTestEnvironment();

  Future<void> open(
    WidgetTester tester,
    Future<void> Function(BuildContext context) show, {
    double scale = 1,
  }) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(brightness: Brightness.light),
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        minScaleFactor: scale,
        maxScaleFactor: scale,
        child: child!,
      ),
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => show(context),
          child: const Text('открыть'),
        ),
      ),
    ));
    await tester.tap(find.text('открыть'));
    await tester.pumpAndSettle();
  }

  for (final scale in const [1.0, 1.3, 2.0]) {
    testWidgets('короткие варианты целы при шрифте $scale', (tester) async {
      int? picked;
      await open(tester, scale: scale, (context) async {
        picked = await showKeycapPicker(
          context,
          title: 'Фильтр',
          selected: 1,
          options: const [
            KeycapOption(0, 'Активные'),
            KeycapOption(1, 'Выполненные', icon: Icons.task_alt_rounded),
            KeycapOption(2, 'День рождения'),
            KeycapOption(3, 'Все'),
          ],
        );
      });

      expect(tester.takeException(), isNull);
      final done = find.widgetWithText(KeycapTile, 'Выполненные');
      expect(tester.widget<KeycapTile>(done).held, isTrue);
      // Одно слово не рвётся на две строки.
      final word = tester.getSize(find.text('Выполненные'));
      expect(word.height, lessThan(20 * scale));
      // Пустых мест в рядах нет: последняя клавиша доходит до края.
      expect(
        tester.getRect(find.widgetWithText(KeycapTile, 'Все')).right,
        closeTo(320 - 16, 0.5),
      );

      await tester.ensureVisible(find.text('Все'));
      await tester.tap(find.text('Все'));
      await tester.pumpAndSettle();
      expect(picked, 3);
    });

    testWidgets('длинные действия целы при шрифте $scale', (tester) async {
      String? picked;
      await open(tester, scale: scale, (context) async {
        picked = await showKeycapMenu(
          context,
          options: const [
            KeycapOption(
              'one',
              'Удалить только эту запись',
              icon: Icons.event_note_rounded,
            ),
            KeycapOption('bell', 'Напоминание', detail: '09:30', lit: true),
            KeycapOption('all', 'Удалить всю серию', danger: true),
          ],
        );
      });

      expect(tester.takeException(), isNull);
      for (final row in find.byType(ChoiceRow).evaluate()) {
        expect(row.size!.height, greaterThanOrEqualTo(44));
        final widget = row.widget as ChoiceRow;
        expect(widget.selected, row.findText('Напоминание'));
      }

      await tester.ensureVisible(find.text('Удалить всю серию'));
      await tester.tap(find.text('Удалить всю серию'));
      await tester.pumpAndSettle();
      expect(picked, 'all');
    });
  }

  testWidgets('«никакой» — тоже выбор, а закрытый лист ничего не меняет',
      (tester) async {
    String? chosen = 'food';
    var changes = 0;
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(brightness: Brightness.light),
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => KeycapSelect<String?>(
            label: 'Бюджет',
            selected: chosen,
            options: const [
              KeycapOption(null, 'Без бюджета'),
              KeycapOption('food', 'Продукты'),
            ],
            onSelected: (value) => setState(() {
              chosen = value;
              changes++;
            }),
          ),
        ),
      ),
    ));
    expect(find.text('Продукты'), findsOneWidget);

    await tester.tap(find.byType(KeycapSelect<String?>));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect((chosen, changes), ('food', 0));

    await tester.tap(find.byType(KeycapSelect<String?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Без бюджета'));
    await tester.pumpAndSettle();
    expect((chosen, changes), (null, 1));
    expect(find.text('Продукты'), findsNothing);
  });
}

extension on Element {
  /// Есть ли внутри такая надпись.
  bool findText(String text) {
    var found = false;
    void visit(Element element) {
      final widget = element.widget;
      if (widget is Text && widget.data == text) found = true;
      element.visitChildren(visit);
    }

    visitChildren(visit);
    return found;
  }
}
