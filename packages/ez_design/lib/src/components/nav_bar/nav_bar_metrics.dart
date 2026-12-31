import 'package:flutter/widgets.dart';

/// Размеры панелей. Только числа: ни цветов, ни поведения.
abstract final class NavBarMetrics {
  /// Ряд клавиш: верхний и нижний одинаковы. Панель — не страница, она не
  /// листается и не тянется, поэтому высота постоянна.
  static const double height = 56;

  /// Поля вокруг ряда кнопок. Снизу больше, чем сверху: под ним ещё идёт
  /// системная безопасная зона.
  static const EdgeInsets padding =
      EdgeInsets.fromLTRB(8, _paddingTop, 8, _paddingBottom);

  /// Высота нижней панели без системной безопасной зоны.
  ///
  /// Слагаемые названы отдельно, потому что константу нельзя сложить из
  /// геттера [EdgeInsets.vertical]: число живёт в одном месте, а читают его
  /// и поля панели, и её высота.
  static const double bottomContentExtent =
      height + _paddingTop + _paddingBottom;

  static const double _paddingTop = 2;
  static const double _paddingBottom = 4;

  /// Щель вокруг каждой клавиши: сквозь неё видна кожа панели.
  static const EdgeInsets keyGap =
      EdgeInsets.symmetric(horizontal: _keyGapSide, vertical: 3);
  static const double _keyGapSide = 2;

  /// Сколько ширины ячейки не достаётся подписи: щели, гнездо и кромка крышки.
  static const double labelInset = _keyGapSide * 2 + 10;

  /// Ниже этого касание перестаёт быть надёжным.
  static const double minimumTouchTarget = 48;

  /// Тень, которой панель приподнята над страницей.
  static const double shadowBlur = 22;
  static const Offset shadowOffset = Offset(0, -8);
  static const double shadowOpacity = 0.24;

  /// Толщина линии, отделяющей панель от страницы.
  static const double topBorderWidth = 1;
  static const double topBorderOpacity = 0.78;

  /// Светящаяся черта над выбранным разделом.
  static const Size mark = Size(34, 3);
}
