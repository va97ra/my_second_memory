import 'memory_type.dart';

/// Название записи по её тексту.
///
/// Отдельного поля названия у записи нет: заголовком служит начало текста,
/// сжатое до одной строки. Пустая запись называется своим видом, чтобы в
/// списках она не была безымянной.
String memoryTitleFromRecord(
  String body,
  MemoryType type,
  String languageCode,
) {
  final title = _titleOf(body);
  return title.isEmpty ? type.label(languageCode) : title;
}

/// Текст хранится отдельно от заголовка. У старых записей он мог быть
/// самостоятельным, у новых заголовок обрывается в том числе на середине тега.
bool isDerivedMemoryTitle(String title, String plainBody) =>
    plainBody.isNotEmpty &&
    (title == plainBody || title == _titleOf(plainBody));

const _titleLength = 48;

/// Одна строка без лишних пробелов, не длиннее [_titleLength] знаков.
String _titleOf(String body) {
  final line = StringBuffer();
  var gap = false;
  for (var i = 0; i < body.length; i++) {
    final char = body[i];
    if (char.trim().isEmpty) {
      gap = true;
      continue;
    }
    if (gap && line.isNotEmpty) line.write(' ');
    gap = false;
    line.write(char);
    if (line.length > _titleLength) {
      return '${line.toString().substring(0, _titleLength)}...';
    }
  }
  return line.toString();
}
