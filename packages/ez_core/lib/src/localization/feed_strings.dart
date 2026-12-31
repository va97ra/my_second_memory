import 'app_strings.dart';
import 'russian_plural.dart';

/// Живая строка ленты и карточка дня.
extension FeedStrings on AppStrings {
  String greeting(int hour) => switch (hour) {
        >= 5 && < 12 => isRu ? 'Доброе утро!' : 'Good morning!',
        >= 12 && < 18 => isRu ? 'Добрый день!' : 'Good afternoon!',
        >= 18 && < 23 => isRu ? 'Добрый вечер!' : 'Good evening!',
        _ => isRu ? 'Доброй ночи!' : 'Good night!',
      };

  String feedDeeds(int count) => isRu
      ? '$count ${russianPlural(count, 'дело', 'дела', 'дел')}'
      : '$count ${count == 1 ? 'thing to do' : 'things to do'}';

  String feedLeft(int count) =>
      isRu ? 'Осталось ${feedDeeds(count)}' : '${feedDeeds(count)} left';
  String get feedAllDone => isRu ? 'Всё сделано' : 'All done';
  String get feedFreeDay => isRu ? 'Свободный день' : 'A free day';
  String get tomorrow => isRu ? 'Завтра' : 'Tomorrow';
  String get feedNow => isRu ? 'Сейчас' : 'Now';

  /// Сколько осталось до дела, [minutes] больше нуля.
  String feedIn(int minutes) {
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    if (hours == 0) {
      return isRu
          ? 'Через $rest ${russianPlural(rest, 'минуту', 'минуты', 'минут')}'
          : 'In $rest ${rest == 1 ? 'minute' : 'minutes'}';
    }
    if (rest == 0) {
      return isRu
          ? 'Через $hours ${russianPlural(hours, 'час', 'часа', 'часов')}'
          : 'In $hours ${hours == 1 ? 'hour' : 'hours'}';
    }
    return isRu ? 'Через $hours ч $rest мин' : 'In $hours h $rest min';
  }

  /// Что идёт после ближайшего дела.
  String feedThen(String? time, String title) => [
        isRu ? 'потом' : 'then',
        if (time != null) isRu ? 'в $time' : 'at $time',
        title,
      ].join(' ');

  String feedAndMore(int count) => isRu ? 'и ещё $count' : 'and $count more';

  String notesCount(int count) => isRu
      ? '$count ${russianPlural(count, 'записка', 'записки', 'записок')}'
      : '$count ${count == 1 ? 'note' : 'notes'}';
}
