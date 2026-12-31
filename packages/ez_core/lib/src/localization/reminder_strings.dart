import 'app_strings.dart';

extension ReminderStrings on AppStrings {
  String get alarmMissed => isRu ? 'Пропущенный сигнал' : 'Missed alert';
  String get alarmSettings =>
      isRu ? 'Будильники и напоминания' : 'Alarms and reminders';
  String get alarmSettingsTitle => isRu ? 'Будильники' : 'Alarms';
  String get alarmCheck => isRu ? 'Проверить расписание' : 'Check schedule';
  String get alarmCheckError =>
      isRu ? 'Не удалось проверить расписание' : 'Couldn’t check the schedule';
  String get alarmOpenError => isRu
      ? 'Не удалось открыть настройки Android. Откройте их в меню телефона.'
      : 'Couldn’t open Android settings. Open them from your phone’s menu.';
  String get alarmUpcoming => isRu ? 'Ближайшие события' : 'Coming up';
  String get alarmNext => isRu ? 'Следующий будильник' : 'Next alarm';
  String get alarmReminder => isRu ? 'Напоминание' : 'Reminder';
  String get alarmNoEvents => isRu ? 'Событий пока нет' : 'No events scheduled';
  String get alarmNoEventsHint => isRu
      ? 'Добавьте напоминание в записи или включите будильник в графике смен.'
      : 'Set a reminder in an entry or turn on an alarm in a shift schedule.';
  String get alarmDevice => isRu ? 'Настройки телефона' : 'Phone settings';
  String get alarmNotificationAccess => isRu ? 'Уведомления' : 'Notifications';
  String get alarmExactAccess => isRu ? 'Точные будильники' : 'Exact alarms';
  String get alarmAllowed => isRu ? 'Разрешены' : 'Allowed';
  String get alarmAllow => isRu ? 'Разрешить' : 'Allow';
  String get alarmNotifyHint => isRu
      ? 'Включите уведомления, чтобы видеть напоминания и слышать будильники.'
      : 'Allow notifications to see reminders and hear alarms.';
  String get alarmExactHint => isRu
      ? 'Разрешите срабатывание в выбранное время.'
      : 'Allow alarms to go off at the scheduled time.';
  String get alarmVolume => isRu ? 'Громкость будильника' : 'Alarm volume';
  String get alarmSilence => isRu
      ? 'При нулевой громкости звонка не будет.'
      : 'Alarms will be silent at zero volume.';
  String get alarmDnd =>
      isRu ? 'Включён режим «Не беспокоить»' : 'Do Not Disturb is on';
  String get alarmDndHint => isRu
      ? 'Проверьте, разрешены ли будильники в этом режиме.'
      : 'Check whether alarms are allowed in this mode.';
  String get alarmChannel => isRu ? 'Звук уведомлений' : 'Notification sound';
  String get alarmChannelHint => isRu
      ? 'В настройках телефона отключён звук или показ уведомлений этой категории.'
      : 'Sound or notifications are off for this category.';
  String get alarmBackground => isRu ? 'Работа в фоне' : 'Background activity';
  String get alarmRestricted => isRu
      ? 'Снимите ограничение в разделе «Батарея», чтобы напоминания приходили вовремя.'
      : 'Remove the restriction under Battery so reminders can arrive on time.';
  String get alarmAutoStart => isRu ? 'Автозапуск' : 'Autostart';
  String get alarmAutoHint => isRu
      ? 'Если звонки пропадают после перезагрузки, разрешите автозапуск ежедневника.'
      : 'If alarms stop after a restart, allow the diary to start automatically.';
  String get alarmFallback => isRu ? 'Мелодия недоступна' : 'Sound unavailable';
  String get alarmFallbackHint => isRu
      ? 'Вместо неё выбран системный звук. Новую мелодию можно задать в записи или графике.'
      : 'The system sound is selected instead. Choose a new sound in the entry or shift schedule.';
  String get alarmBlocked =>
      isRu ? 'Телефон блокирует сигналы' : 'Your phone is blocking alerts';
  String get alarmBlockedHint => isRu
      ? 'Проверьте разрешения ниже. Время событий сохранено.'
      : 'Check the permissions below. Your scheduled times are saved.';
  String get alarmSystemMuted => isRu
      ? 'В телефоне не выбрана мелодия будильника.'
      : 'No default alarm sound is selected on your phone.';
  String get alarmPageHint => isRu
      ? 'Здесь видно, когда сработают ближайшие сигналы. Нажмите на настройку, чтобы изменить её в телефоне. После принудительной остановки приложения откройте ежедневник снова.'
      : 'See upcoming alerts and tap a setting to change it on your phone. After a force stop, reopen the diary.';
}
