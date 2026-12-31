import 'dart:convert';

import 'package:http/http.dart' as http;

/// Проверяем только последний стабильный выпуск. Даже если он содержит
/// одни APK, не предлагаем установщик из более ранних версий дневника.
class WindowsReleaseSource {
  WindowsReleaseSource({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;
  static const _repo = 'va97ra/my_second_memory';
  static final _endpoint =
      Uri.https('api.github.com', '/repos/$_repo/releases/latest');
  static final _installer = RegExp(
    r'^Ezhednevnik-V2-Setup-\d+\.\d+\.\d+-x64\.exe$',
    caseSensitive: false,
  );

  /// null означает проверенный выпуск без установщика. Ошибки сети или
  /// формата нельзя выдавать за отсутствие программы.
  Future<Uri?> latest() async {
    final response =
        await _client.get(_endpoint).timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) {
      throw http.ClientException('HTTP ${response.statusCode}', _endpoint);
    }
    final release = jsonDecode(utf8.decode(response.bodyBytes));
    if (release
        case {
          'tag_name': final String tag,
          'assets': final List<dynamic> assets
        } when tag.trim().isNotEmpty && tag != '.' && tag != '..') {
      for (final asset in assets) {
        if (asset is! Map || asset['name'] is! String) {
          throw const FormatException('Malformed release asset');
        }
        if (!_installer.hasMatch(asset['name'] as String)) continue;
        if (asset case {'state': 'uploaded', 'size': final int size}
            when size > 0) {
          // Ссылка указывает на проверенный выпуск, даже если latest сменился.
          return Uri(
            scheme: 'https',
            host: 'github.com',
            pathSegments: [..._repo.split('/'), 'releases', 'tag', tag],
          );
        }
      }
      return null;
    }
    throw const FormatException('Malformed GitHub release');
  }

  void close() => _client.close();
}
