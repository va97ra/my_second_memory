import 'dart:async';

import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Главная кнопка страницы берёт цвет раздела сама, без своего стиля.
void main() {
  final theme = buildNotebookTheme(
    brightness: Brightness.dark,
    colors: const AppThemeColors(Brightness.dark),
  );

  Future<Color> faceOf(
    WidgetTester tester,
    AppSection? section, {
    bool enabled = true,
  }) async {
    final button = FilledButton(
      onPressed: enabled ? () {} : null,
      child: const Text('Сохранить'),
    );
    await tester.pumpWidget(MaterialApp(
      theme: theme,
      home: section == null
          ? button
          : SectionTheme(section: section, child: button),
    ));
    await tester.pumpAndSettle();
    return tester.widget<Keycap>(find.byType(Keycap)).face;
  }

  testWidgets('кнопка залита цветом открытого раздела', (tester) async {
    expect(await faceOf(tester, AppSection.shopping), AppPalette.turquoise);
    expect(await faceOf(tester, AppSection.converter), AppPalette.violet);
  });

  testWidgets('выключенная кнопка одна и та же в любом разделе',
      (tester) async {
    final plain = await faceOf(tester, null, enabled: false);
    expect(await faceOf(tester, AppSection.finance, enabled: false), plain);
  });

  testWidgets('окно, открытое со страницы, того же цвета, что и она',
      (tester) async {
    late BuildContext page;
    await tester.pumpWidget(MaterialApp(
      theme: theme,
      home: SectionTheme(
        section: AppSection.shopping,
        child: Builder(builder: (context) {
          page = context;
          return const SizedBox();
        }),
      ),
    ));
    late BuildContext window;
    unawaited(showDialog<void>(
      context: page,
      builder: (context) {
        window = context;
        return const SizedBox();
      },
    ));
    await tester.pumpAndSettle();

    expect(SectionScope.of(window), AppSection.shopping);
    final inWindow = Theme.of(window);
    expect(
      inWindow.checkboxTheme.fillColor!.resolve({WidgetState.selected}),
      AppPalette.turquoise,
    );
    final field = inWindow.inputDecorationTheme.focusedBorder!.borderSide.color;
    expect(inWindow.textButtonTheme.style!.foregroundColor!.resolve({}), field);
    final sheet = AppSurfacePalette.of(window).panelSurface;
    expect(contrastBetween(field, sheet), greaterThanOrEqualTo(4.5));
  });
}
