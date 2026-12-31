import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Ear implements PressFeedback {
  final heard = <String>[];

  @override
  void press(PressFeel feel) => heard.add('нажали');

  @override
  void release(PressFeel feel) => heard.add('отпустили');
}

/// Сколько вещь молчит под пальцем и не врёт ли, когда страницу листают.
void main() {
  late _Ear ear;
  setUp(() => ear = _Ear());

  Future<void> pump(WidgetTester tester, Widget body) => tester.pumpWidget(
        PressFeedbackScope(
          feedback: ear,
          child: MaterialApp(
            theme: buildAppTheme(brightness: Brightness.light),
            home: Scaffold(body: body),
          ),
        ),
      );

  const key = ValueKey('key');
  Widget keycap({VoidCallback? onTap}) => KeycapButton(
        key: key,
        face: Colors.blue,
        onTap: onTap ?? () {},
        child: const SizedBox(width: 60, height: 50),
      );
  Widget scrolling(Widget child) =>
      ListView(children: [child, const SizedBox(height: 3000)]);

  testWidgets('клавиша на месте отвечает в миг касания', (tester) async {
    await pump(tester, Center(child: keycap()));
    final finger = await tester.press(find.byKey(key));
    expect(ear.heard, ['нажали']);
    await finger.up();
    expect(ear.heard, ['нажали', 'отпустили']);
    await tester.pumpAndSettle();
  });

  for (final (name, child) in [
    ('клавиша', keycap()),
    (
      'кнопка Material',
      FilledButton(key: key, onPressed: () {}, child: const Text('Готово'))
    ),
  ]) {
    testWidgets('$name на листаемой странице отвечает через 40 мс',
        (tester) async {
      await pump(tester, scrolling(child));
      final finger = await tester.press(find.byKey(key));
      await tester.pump(const Duration(milliseconds: 39));
      expect(ear.heard, isEmpty);
      await tester.pump(const Duration(milliseconds: 1));
      expect(ear.heard, ['нажали']);
      await finger.up();
      await tester.pumpAndSettle();
      expect(ear.heard, ['нажали', 'отпустили']);
    });

    testWidgets('$name молчит, когда страницу листают прямо по ней',
        (tester) async {
      await pump(tester, scrolling(child));
      await tester.drag(find.byKey(key), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(ear.heard, isEmpty);
    });
  }

  testWidgets('быстрый тап слышно целиком и один раз', (tester) async {
    var taps = 0;
    await pump(tester, scrolling(keycap(onTap: () => taps++)));
    await tester.tap(find.byKey(key));
    await tester.pumpAndSettle();
    expect(ear.heard, ['нажали', 'отпустили']);
    expect(taps, 1);
  });

  testWidgets('погашенная кнопка молчит', (tester) async {
    await pump(
      tester,
      const Center(
        child: FilledButton(key: key, onPressed: null, child: Text('Готово')),
      ),
    );
    await tester.tap(find.byKey(key), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(ear.heard, isEmpty);
  });
}
