import 'app_strings.dart';
import 'russian_plural.dart';

/// Строки настроек: сводка сверху, отклик кнопок и оценка в магазине.
extension SettingsStrings on AppStrings {
  /// Сколько прошло с [then], одной крупной мерой.
  String timeAgo(DateTime then, DateTime now) {
    final gone = now.difference(then);
    if (gone.inMinutes < 1) return isRu ? 'только что' : 'just now';
    final (count, ru, en) = switch (gone) {
      _ when gone.inHours < 1 => (
          gone.inMinutes,
          ('минуту', 'минуты', 'минут'),
          'minute',
        ),
      _ when gone.inDays < 1 => (
          gone.inHours,
          ('час', 'часа', 'часов'),
          'hour',
        ),
      _ when gone.inDays < 14 => (
          gone.inDays,
          ('день', 'дня', 'дней'),
          'day',
        ),
      _ when gone.inDays < 60 => (
          gone.inDays ~/ 7,
          ('неделю', 'недели', 'недель'),
          'week',
        ),
      _ => (gone.inDays ~/ 30, ('месяц', 'месяца', 'месяцев'), 'month'),
    };
    if (!isRu) return '$count $en${count == 1 ? '' : 's'} ago';
    final unit = russianPlural(count, ru.$1, ru.$2, ru.$3);
    // «Час назад», а не «1 час назад»: так говорят.
    return count == 1 ? '$unit назад' : '$count $unit назад';
  }

  String get safetyPinOn => isRu ? 'включён' : 'on';
  String get safetyPinOff => isRu ? 'выключен' : 'off';
  String get safetyCloud => isRu ? 'Облако' : 'Cloud';
  String get safetyCloudSyncing => isRu ? 'идёт обмен' : 'syncing';
  String get safetyCloudOff => isRu ? 'не подключено' : 'not connected';
  String get safetyCloudVault => isRu ? 'нужен пароль' : 'password needed';
  String get safetyCloudError => isRu ? 'ошибка' : 'error';
  String get safetyBackup => isRu ? 'Копия' : 'Backup';
  String get safetyBackupCreate => isRu ? 'создать' : 'create';

  String get settingsBackupStale =>
      isRu ? 'Пора обновить резервную копию' : 'Time to update the backup';
  String get settingsSuggestBackup =>
      isRu ? 'Создайте резервную копию' : 'Create a backup';
  String get settingsBackupFresh =>
      isRu ? 'Копия сохранена недавно' : 'Backup saved recently';

  String get settingsHints => isRu ? 'Подсказки' : 'Hints';
  String get settingsHolidays => isRu ? 'Праздники' : 'Holidays';
  String get settingsObservances =>
      isRu ? 'Международные дни' : 'International observances';
  String get settingsData => isRu ? 'Данные' : 'Data';
  String get settingsRecordFont => isRu ? 'Шрифт записей' : 'Record font';

  String get presses => isRu ? 'Нажатия' : 'Presses';
  String get pressesSoundAndHaptics =>
      isRu ? 'Звук и вибрация' : 'Sound and vibration';
  String get pressesOff => isRu ? 'Выключены' : 'Off';
  String get pressSoundsRestore =>
      isRu ? 'Вернуть как было' : 'Restore original';
  String get pressSound => isRu ? 'Звук' : 'Sound';
  String get pressHaptics => isRu ? 'Вибрация' : 'Vibration';

  String get rateInStore => isRu ? 'Оценить в RuStore' : 'Rate in RuStore';
  String get rateInStoreNote =>
      isRu ? 'И написать, чего не хватает' : 'And tell us what is missing';
  String get windowsVersion => isRu ? 'Версия для Windows' : 'Windows version';
  String get windowsVersionNote => isRu
      ? 'Проверить, доступен ли установщик на GitHub'
      : 'Check GitHub for the Windows installer';
  String get windowsChecking => isRu
      ? 'Проверяем последний выпуск на GitHub…'
      : 'Checking the latest GitHub release…';
  String get windowsNotAvailable => isRu
      ? 'В последнем выпуске пока нет установщика для Windows. Загляните позже.'
      : 'The latest release has no Windows installer yet. Check back later.';
  String get windowsCheckFailed => isRu
      ? 'Не удалось проверить выпуск на GitHub. Попробуйте ещё раз.'
      : 'Couldn’t check the release on GitHub. Please try again.';
  String get windowsAvailable => isRu
      ? 'Откройте ссылку на компьютере и скачайте установщик .exe. Чтобы видеть одни и те же записи на обоих устройствах, включите синхронизацию.'
      : 'Open the link on your PC and download the .exe installer. Turn on sync to see the same entries on both devices.';
  String get copyReleaseLink => isRu ? 'Скопировать ссылку' : 'Copy link';
  String get openRelease => isRu ? 'Открыть GitHub' : 'Open GitHub';
  String get releaseLinkCopied => isRu ? 'Ссылка скопирована' : 'Link copied';
  String get copyLinkFailed =>
      isRu ? 'Не удалось скопировать ссылку' : 'Couldn’t copy the link';
  String get openLinkFailed =>
      isRu ? 'Не удалось открыть ссылку' : 'Couldn’t open the link';
}
