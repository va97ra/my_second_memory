import 'package:flutter/widgets.dart';

/// Что нажали. У каждой вещи свой толчок и свой звук.
enum PressFeel {
  /// Обычная кнопка. Толчок под палец сразу и ещё один, мягче, когда отпустили.
  key(travels: true),

  /// Клавиша прибора, калькулятора и конвертера.
  typing(travels: true),

  /// Клавиша панели разделов.
  latch(travels: true),

  /// Доход и расход.
  coin(travels: true),

  /// Строка списка. Отвечает, только когда нажатие состоялось: страницу
  /// листают прямо по ней, и каждое касание толкать нельзя.
  soft,

  /// День календаря: по месяцу тоже листают.
  day,

  /// Листок на стене: бумага шуршит, когда его снимают.
  card,

  /// Переключатель включили.
  switchOn,

  /// Переключатель выключили.
  switchOff,

  /// Покупка отмечена.
  done,

  /// Печать ударила по листку сделанного дела.
  seal,

  /// Запись удалили: листок смяли.
  discard,

  /// Перевернули страницу.
  page,

  /// Палец ведёт по шкале, и под ним прошло деление. Только толчок.
  tick;

  const PressFeel({this.travels = false});

  /// Есть ли у вещи ход: она отвечает и под пальцем, и когда её отпустили.
  final bool travels;
}

/// Сколько слышно шуршание [PressFeel.page]. Бумага движется ровно столько же:
/// звук и движение кончаются вместе.
const paperRustle = Duration(milliseconds: 390);

/// Как телефон отвечает на палец: толчком и звуком. Оформление не знает, чем
/// это делается на телефоне и на компьютере, — это знает приложение.
abstract interface class PressFeedback {
  void press(PressFeel feel);

  void release(PressFeel feel);
}

/// Раздаёт отклик всем кнопкам под собой. Без него кнопки молчат.
class PressFeedbackScope extends InheritedWidget {
  const PressFeedbackScope({
    required this.feedback,
    required super.child,
    super.key,
  });

  final PressFeedback feedback;

  /// Кнопка спрашивает отклик в миг нажатия и на его смену не подписана:
  /// выбор другого звука не должен перестраивать все кнопки.
  static PressFeedback? of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PressFeedbackScope>()?.feedback;

  @override
  bool updateShouldNotify(PressFeedbackScope oldWidget) => false;
}
