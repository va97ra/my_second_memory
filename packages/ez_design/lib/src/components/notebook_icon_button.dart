import 'package:flutter/material.dart';

import '../themes/app_section.dart';
import 'keycap/keycap_style.dart';

/// Сторона кнопки-значка в шапке и в формах: меньше 44 палец промахивается.
const double notebookIconButtonSize = 44;

/// Сторона кнопки-значка на карточке, где место считано.
const double notebookCardButtonSize = 34;

/// Кнопка-значок: квадратная клавиша из материала темы.
///
/// [onCard] — маленькая, без невидимых полей вокруг.
ButtonStyle notebookIconButtonStyle({
  Color? foregroundColor,
  bool onCard = false,
}) {
  final size =
      Size.square(onCard ? notebookCardButtonSize : notebookIconButtonSize);
  return IconButton.styleFrom(
    foregroundColor: foregroundColor,
    minimumSize: size,
    maximumSize: size,
    padding: EdgeInsets.zero,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  );
}

/// Главная кнопка страницы: та же клавиша, залитая цветом раздела.
ButtonStyle sectionIconButtonStyle(BuildContext context) =>
    notebookIconButtonStyle().merge(
      keycapInColor(
        Theme.of(context).iconButtonTheme.style,
        SectionScope.of(context).color(context),
      ),
    );
