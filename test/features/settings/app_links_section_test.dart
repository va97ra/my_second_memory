import 'dart:async';

import 'package:ezhednevnik_v2/src/features/settings/state/app_links.dart';
import 'package:ezhednevnik_v2/src/features/settings/ui/widgets/app_links_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/widget_test_harness.dart';

void main() {
  useTestEnvironment();

  Future<void> pump(
    WidgetTester tester, {
    double scale = 1,
    String lang = 'ru',
    Future<Uri?> Function()? check,
    AppLinks? links,
  }) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(testProviderScope(
      overrides: [
        if (check != null)
          windowsReleaseProvider.overrideWith((ref) => check()),
        if (links != null) appLinksProvider.overrideWithValue(links),
      ],
      child: MaterialApp(
        locale: Locale(lang),
        supportedLocales: const [Locale('ru'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: scale,
          maxScaleFactor: scale,
          child: child!,
        ),
        home: const Scaffold(
          body: SingleChildScrollView(child: AppLinksSection()),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  final store = find.byKey(const ValueKey('settings_rate_app'));
  final windows = find.byKey(const ValueKey('settings_windows_version'));

  testWidgets('на телефоне рядом с RuStore есть версия для Windows',
      (tester) async {
    for (final scale in [1.0, 2.0]) {
      await pump(tester, scale: scale);
      expect(store, findsOneWidget);
      expect(windows, findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('на самой Windows за ней не зовут', (tester) async {
    await pump(tester);
    expect(store, findsOneWidget);
    expect(windows, findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('проверка только при нажатии, выпуск без Windows на узком экране',
      (tester) async {
    var calls = 0;
    final response = Completer<Uri?>();
    await pump(tester, scale: 2, check: () {
      calls++;
      return response.future;
    });
    expect(calls, 0);
    await tester.tap(windows);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('Проверяем последний'), findsOneWidget);
    expect(calls, 1);
    response.complete(null);
    await tester.pumpAndSettle();
    expect(find.textContaining('пока нет установщика'), findsOneWidget);
    expect(find.text('Открыть GitHub'), findsNothing);
    expect(find.text('Скопировать ссылку'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Закрыть'));
    await tester.pumpAndSettle();
    expect(calls, 1);
  });

  testWidgets('отказ сети, повтор, копирование и открытие одного выпуска',
      (tester) async {
    var calls = 0;
    final links = _Links();
    final page = Uri.parse(
        'https://github.com/va97ra/my_second_memory/releases/tag/v1.3.0');
    await pump(tester, lang: 'en', scale: 2, links: links, check: () async {
      if (++calls == 1) throw TimeoutException('network');
      return page;
    });
    await tester.tap(windows);
    await tester.pumpAndSettle();
    expect(find.textContaining('Couldn’t check'), findsOneWidget);
    expect(find.text('Copy link'), findsNothing);
    await tester.pump(const Duration(seconds: 10));
    expect(calls, 1);
    Future<void> press(String text) async {
      final button = find.text(text);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    await press('Retry');
    expect(calls, 2);
    expect(links.opened, isEmpty);
    await press('Copy link');
    expect(links.copied, [page]);
    expect(find.text('Link copied'), findsOneWidget);
    links.allow = false;
    await press('Copy link');
    expect(find.text('Couldn’t copy the link'), findsOneWidget);
    await press('Open GitHub');
    expect(find.text('Couldn’t open the link'), findsOneWidget);
    links.allow = true;
    await press('Open GitHub');
    expect(links.opened, [page, page]);
    expect(find.text('Couldn’t open the link'), findsNothing);
    expect(calls, 2);
  });

  testWidgets(
      'закрытие до ответа и повторный вход не используют старый результат',
      (tester) async {
    final first = Completer<Uri?>();
    var calls = 0;
    await pump(tester, check: () async => ++calls == 1 ? first.future : null);
    await tester.tap(windows);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Закрыть'));
    await tester.pumpAndSettle();
    await tester.tap(windows);
    await tester.pumpAndSettle();
    first.complete(Uri.parse('https://github.com'));
    await tester.pumpAndSettle();
    expect(find.textContaining('пока нет установщика'), findsOneWidget);
    expect(find.text('Скопировать ссылку'), findsNothing);
    expect(calls, 2);
  });

  testWidgets('при отказе магазина виден ответ, GitHub не запрашивается',
      (tester) async {
    final links = _Links()..allow = false;
    await pump(tester, links: links, check: () => fail('Не нажимали Windows'));
    await tester.tap(store);
    await tester.pumpAndSettle();
    expect(find.text('Не удалось открыть ссылку'), findsOneWidget);
    expect(links.opened, [AppLinks.store]);
  });
}

class _Links implements AppLinks {
  final opened = <Uri>[];
  final copied = <Uri>[];
  var allow = true;

  @override
  Future<bool> open(Uri page) async {
    opened.add(page);
    return allow;
  }

  @override
  Future<bool> copy(Uri page) async {
    copied.add(page);
    return allow;
  }
}
