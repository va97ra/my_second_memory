import 'dart:async';
import 'dart:convert';

import 'package:ez_data/ez_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const name = 'Ezhednevnik-V2-Setup-1.3.0-x64.exe';
  const ready = {'name': name, 'state': 'uploaded', 'size': 12345};
  Future<Uri?> check(Object? body, {int status = 200}) {
    final source = WindowsReleaseSource(client: MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.toString(),
          'https://api.github.com/repos/va97ra/my_second_memory/releases/latest');
      expect(request.bodyBytes, isEmpty);
      expect(request.headers.containsKey('authorization'), isFalse);
      return http.Response.bytes(utf8.encode(jsonEncode(body)), status);
    }));
    addTearDown(source.close);
    return source.latest();
  }

  test('ссылка только на выпуск проекта с готовым установщиком', () async {
    final link = await check({
      'tag_name': 'v1.3.0',
      'html_url': 'https://other.example',
      'assets': [
        {'name': 'mobile.apk'},
        {...ready, 'browser_download_url': 'https://other.example'},
      ],
    });
    expect(link.toString(),
        'https://github.com/va97ra/my_second_memory/releases/tag/v1.3.0');
  });

  test('одни APK, ZIP, чужой exe или незавершённая загрузка', () async {
    for (final files in [
      [],
      [
        {'name': 'app-release.apk'},
        {'name': 'app-arm64.apk'}
      ],
      [
        {'name': 'desktop.zip'}
      ],
      [
        {...ready, 'name': 'wrong.exe'}
      ],
      [
        {...ready, 'name': '$name.zip'}
      ],
      [
        {...ready, 'size': 0}
      ],
      [
        {...ready, 'state': 'starter'}
      ],
    ]) {
      expect(await check({'tag_name': 'v1.0.7', 'assets': files}), isNull);
    }
  });

  test('ошибка проверки отличается от отсутствия установщика', () async {
    for (final code in [403, 404, 429, 503]) {
      await expectLater(
          check({}, status: code), throwsA(isA<http.ClientException>()));
    }
    for (final payload in [
      null,
      {},
      {'tag_name': '', 'assets': []},
      {
        'tag_name': 'v1',
        'assets': [null]
      },
      {'tag_name': 'v1', 'assets': 'files'},
    ]) {
      await expectLater(check(payload), throwsFormatException);
    }
  });

  testWidgets('ответ не ждём бесконечно', (tester) async {
    final never = Completer<http.Response>();
    final source =
        WindowsReleaseSource(client: MockClient((_) => never.future));
    addTearDown(source.close);
    final checked =
        expectLater(source.latest(), throwsA(isA<TimeoutException>()));
    await tester.pump(const Duration(seconds: 9));
    await checked;
  });
}
