import 'package:ez_design/ez_design.dart';

import 'press_sound.dart';

/// Место в приложении, у которого свой звук. Изначально он подобран по смыслу
/// вещи, а человек может поставить любой другой.
enum PressPlace {
  /// Обычные кнопки и строки списков.
  button(PressSound.soft),

  /// Дни в календаре.
  day(PressSound.tap),

  /// Клавиши панели разделов.
  panel(PressSound.latch),

  /// Клавиши калькулятора и конвертера.
  device(PressSound.typing),

  /// Листки на стене.
  card(PressSound.card),

  /// Доход и расход.
  money(PressSound.coin),

  /// Переключатели.
  toggle(PressSound.toggle),

  /// Отмеченная покупка.
  done(PressSound.check),

  /// Печать на сделанном деле.
  seal(PressSound.seal),

  /// Удалённая запись.
  discard(PressSound.crumple),

  /// Перевёрнутая страница.
  page(PressSound.page);

  const PressPlace(this.usual);

  /// Звук, который стоит, пока человек не выбрал свой.
  final PressSound usual;

  /// Где нажали. Шкала под пальцем только толкает, и места у неё нет.
  static PressPlace? of(PressFeel feel) => switch (feel) {
        PressFeel.key || PressFeel.soft => button,
        PressFeel.day => day,
        PressFeel.latch => panel,
        PressFeel.typing => device,
        PressFeel.card => card,
        PressFeel.coin => money,
        PressFeel.switchOn || PressFeel.switchOff => toggle,
        PressFeel.done => done,
        PressFeel.seal => seal,
        PressFeel.discard => discard,
        PressFeel.page => page,
        PressFeel.tick => null,
      };
}
