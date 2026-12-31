/// Только известные этапы. Имена провайдеров и параметры операций
/// могут содержать идентификаторы, текст записей и реквизиты.
enum ErrorArea {
  flutter,
  platform,
  provider,
  startup,
  save,
  backupExport,
  backupImport,
  security,
  sync,
  notifications,
  android,
  legacy,
}

enum ProcessFailure { crash, nativeCrash, notResponding, initialization }

/// Служебные данные конкретной установки. Сведения об устройстве, логины
/// и сообщения исключений не входят в формат.
class JournalBuild {
  const JournalBuild({required this.version, required this.androidApi});

  final String version;
  final int androidApi;

  String? get line {
    final value = 'Android $androidApi app $version';
    return _build.hasMatch(value) ? value : null;
  }
}

final _build = RegExp(
    r'^Android [0-9]{1,3} app [0-9]{1,4}\.[0-9]{1,4}\.[0-9]{1,4}\+[0-9]{1,10}$');
final _type =
    RegExp(r'^_?[A-Za-z][a-zA-Z0-9_]{0,70}(?:Error|Exception|Failure)$');
final _header = RegExp(r'^=== ([0-9TZ.:-]{19,27}) ===$', multiLine: true);
final _place = RegExp(
  r'^package:(?:ezhednevnik_v2|ez_core|ez_domain|ez_data|ez_design|flutter|riverpod|flutter_riverpod|drift|flutter_local_notifications)/'
  r'(?:[a-z0-9_]{1,64}/){0,12}[a-z0-9_]{1,80}\.dart:\d{1,7}:\d{1,6}$',
);

const _maxFrames = 16;

/// Из стека извлекаем только строки исходников из пакетов. URI файлов,
/// аргументы функций и сообщения платформы отбрасываем до записи на диск.
Iterable<String> _locations(StackTrace? stack) sync* {
  if (stack == null) return;
  for (final line in stack.toString().split('\n').take(100)) {
    if (!line.startsWith('#') || !line.endsWith(')')) continue;
    final start = line.lastIndexOf('(package:');
    if (start < 0) continue;
    final place = line.substring(start + 1, line.length - 1);
    if (_place.hasMatch(place)) yield place;
  }
}

String errorJournalEntry(Object error, StackTrace? stack, DateTime at,
    ErrorArea area, JournalBuild? build) {
  final type =
      error is ProcessFailure ? error.name : error.runtimeType.toString();
  final safeType =
      error is ProcessFailure || _type.hasMatch(type) ? type : 'Error';
  return [
    '=== ${at.toIso8601String()} ===',
    '${area.name} $safeType',
    if (build?.line case final String line) line,
    ..._locations(stack).take(_maxFrames),
    '',
  ].join('\n');
}

/// Никогда не выдаём исходный файл как отчёт. Из старого формата
/// сохраняем только время сбоя. Повреждённый хвост не открывает доступ
/// к произвольной строке между записями.
String safeJournal(String text) {
  final result = StringBuffer();
  final headers = _header.allMatches(text).toList();
  for (var i = 0; i < headers.length; i++) {
    final header = headers[i];
    final time = DateTime.tryParse(header[1]!);
    if (time == null || time.toIso8601String() != header[1]) continue;
    result.writeln(header[0]);
    final end = i + 1 == headers.length ? text.length : headers[i + 1].start;
    final lines = text.substring(header.end, end).split('\n').skip(1);
    final fields = lines.isEmpty ? <String>[] : lines.first.split(' ');
    if (fields.length != 2 ||
        !ErrorArea.values.any((e) => e.name == fields.first) ||
        !(fields.last == 'Error' ||
            _type.hasMatch(fields.last) ||
            ProcessFailure.values.any((e) => e.name == fields.last))) {
      result.writeln('legacy Error');
      continue;
    }
    result.writeln(lines.first);
    for (final line in lines.skip(1).take(_maxFrames + 1)) {
      if (_build.hasMatch(line) || _place.hasMatch(line)) result.writeln(line);
    }
  }
  return result.toString();
}

/// Все разрешённые символы ASCII. Оставляем только целые записи.
String newestEntries(String text, int bytes) {
  if (text.length <= bytes) return text;
  final start = text.indexOf('=== ', text.length - bytes);
  return start < 0 ? '' : text.substring(start);
}
