import 'dart:convert';

/// Сверяет содержимое и число повторов строк. Порядок полей задаёт модель,
/// порядок строк в SQLite не гарантирован.
bool sameJsonRows(List<Object?> a, List<Object?> b) {
  if (a.length != b.length) return false;
  final left = a.map(jsonEncode).toList()..sort();
  final right = b.map(jsonEncode).toList()..sort();
  for (var i = 0; i < left.length; i++) {
    if (left[i] != right[i]) return false;
  }
  return true;
}
