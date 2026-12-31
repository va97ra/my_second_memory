import 'app_destination.dart';

/// Какой пункт нижней панели подсвечен на этом адресе.
///
/// Пункт — свойство адреса, а не страницы: одну и ту же запись открывают и из
/// ленты, и из календаря, и различает их только адрес. Спрошенный явно
/// (`?panel=`) сильнее таблицы: он помнит, откуда пришли.
///
/// `null` — адрес ничей, и панель подсветит свой первый пункт.
String? panelIdForLocation(Uri location) {
  final asked = location.queryParameters['panel'];
  if (asked != null && asked.isNotEmpty) return asked;

  final path = location.path;
  return switch (path) {
    '/' => 'feed',
    '/memory' || '/security' => 'settings',
    '/memory/new' => 'calendar',
    '/notes' || '/memory/note/new' => 'notes',
    _ when path.startsWith('/calendar') => 'calendar',
    _ when path.startsWith('/shopping') => 'shopping',
    _ when path.startsWith('/settings') => 'settings',
    _ when path.startsWith('/memory') => 'feed',
    _ => null,
  };
}

/// Какой инструмент верхней панели открыт на этом адресе.
///
/// Вложенная страница — лимит внутри финансов — остаётся в своём инструменте:
/// его кнопка подсвечена, и нажатие на неё возвращает на шаг назад.
String? toolIdForLocation(Uri location, List<AppDestination> tools) {
  final path = location.path;
  for (final tool in tools) {
    if (path == tool.location || path.startsWith('${tool.location}/')) {
      return tool.id;
    }
  }
  return null;
}
