import 'package:flutter/material.dart';

import '../../../../app/feel/press_place.dart';
import '../../../../app/feel/press_sound.dart';

/// Как места, где слышно нажатие, названы в настройках.
extension PressPlaceLabel on PressPlace {
  String label({required bool isRu}) => switch (this) {
        PressPlace.button => isRu ? 'Кнопки и строки' : 'Buttons and rows',
        PressPlace.day => isRu ? 'Дни календаря' : 'Calendar days',
        PressPlace.panel => isRu ? 'Панель разделов' : 'Section bar',
        PressPlace.device => isRu ? 'Калькулятор' : 'Calculator',
        PressPlace.card => isRu ? 'Листки' : 'Paper notes',
        PressPlace.money => isRu ? 'Доход и расход' : 'Income and expense',
        PressPlace.toggle => isRu ? 'Переключатели' : 'Switches',
        PressPlace.done => isRu ? 'Отметка о покупке' : 'Bought mark',
        PressPlace.seal => isRu ? 'Печать «Выполнено»' : 'Done stamp',
        PressPlace.discard => isRu ? 'Удаление' : 'Deleting',
        PressPlace.page => isRu ? 'Перелистывание' : 'Page turning',
      };

  IconData get icon => switch (this) {
        PressPlace.button => Icons.touch_app_outlined,
        PressPlace.day => Icons.calendar_month_outlined,
        PressPlace.panel => Icons.space_dashboard_outlined,
        PressPlace.device => Icons.calculate_outlined,
        PressPlace.card => Icons.sticky_note_2_outlined,
        PressPlace.money => Icons.payments_outlined,
        PressPlace.toggle => Icons.toggle_on_outlined,
        PressPlace.done => Icons.shopping_basket_outlined,
        PressPlace.seal => Icons.approval_outlined,
        PressPlace.discard => Icons.delete_outline_rounded,
        PressPlace.page => Icons.auto_stories_outlined,
      };
}

extension PressSoundLabel on PressSound {
  String label({required bool isRu}) => switch (this) {
        PressSound.soft => isRu ? 'Щелчок' : 'Click',
        PressSound.tap => isRu ? 'Касание' : 'Tap',
        PressSound.wood => isRu ? 'Дерево' : 'Wood',
        PressSound.typing => isRu ? 'Клавиатура' : 'Keyboard',
        PressSound.typewriter => isRu ? 'Машинка' : 'Typewriter',
        PressSound.latch => isRu ? 'Защёлка' : 'Latch',
        PressSound.toggle => isRu ? 'Тумблер' : 'Toggle',
        PressSound.pen => isRu ? 'Ручка' : 'Pen',
        PressSound.bubble => isRu ? 'Пузырёк' : 'Bubble',
        PressSound.pop => isRu ? 'Пупырка' : 'Bubble wrap',
        PressSound.cork => isRu ? 'Пробка' : 'Cork',
        PressSound.drop => isRu ? 'Капля' : 'Drop',
        PressSound.stone => isRu ? 'Камешек' : 'Pebble',
        PressSound.cup => isRu ? 'Чашка' : 'Cup',
        PressSound.coin => isRu ? 'Монета' : 'Coin',
        PressSound.seal => isRu ? 'Печать' : 'Stamp',
        PressSound.marimba => isRu ? 'Маримба' : 'Marimba',
        PressSound.kalimba => isRu ? 'Калимба' : 'Kalimba',
        PressSound.harp => isRu ? 'Арфа' : 'Harp',
        PressSound.musicBox => isRu ? 'Шкатулка' : 'Music box',
        PressSound.glass => isRu ? 'Бокал' : 'Glass',
        PressSound.check => isRu ? 'Две ноты' : 'Two notes',
        PressSound.card => isRu ? 'Листок' : 'Note',
        PressSound.page => isRu ? 'Страница' : 'Page',
        PressSound.crumple => isRu ? 'Комок' : 'Crumple',
        PressSound.off => isRu ? 'Без звука' : 'No sound',
      };
}

extension PressSoundFamilyLabel on PressSoundFamily {
  /// Тишина стоит отдельно, рядом с названием места.
  String? label({required bool isRu}) => switch (this) {
        PressSoundFamily.keys => isRu ? 'Клавиши' : 'Keys',
        PressSoundFamily.things => isRu ? 'Предметы' : 'Things',
        PressSoundFamily.notes => isRu ? 'Ноты' : 'Notes',
        PressSoundFamily.paper => isRu ? 'Бумага' : 'Paper',
        PressSoundFamily.silence => null,
      };
}
