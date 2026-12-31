import 'package:flutter/widgets.dart';

import '../../themes/app_section.dart';

/// Кнопка панели оболочки — то, что верхняя и нижняя панели рисуют.
///
/// Здесь нет ни маршрута, ни ветки, ни условий: панель не знает, что случится
/// по нажатию, и потому не растёт от каждой новой кнопки. Куда ведёт кнопка,
/// решает приложение.
@immutable
class NavBarItem {
  const NavBarItem({
    required this.id,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.section,
  });

  /// Стабильный ключ. Панель добавляет свой префикс, поэтому тесты находят
  /// кнопку по смыслу, а не по порядковому номеру.
  final String id;
  final IconData icon;

  /// Тот же значок, залитый: стоит у выбранной кнопки.
  final IconData selectedIcon;
  final String label;

  /// Чьим цветом горит выбранная кнопка.
  final AppSection section;
}
