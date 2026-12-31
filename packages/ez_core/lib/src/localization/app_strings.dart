import 'package:flutter/widgets.dart';

class AppStrings {
  AppStrings(this.locale);

  final Locale locale;

  static const supportedLocales = [Locale('ru'), Locale('en')];

  static AppStrings of(BuildContext context) {
    return AppStrings(Localizations.localeOf(context));
  }

  bool get isRu => locale.languageCode == 'ru';

  String get searchAllDates =>
      isRu ? 'Поиск по всем датам' : 'Search all dates';
  String get searchNotes => isRu ? 'Поиск по запискам' : 'Search notes';
  String get closeSearch => isRu ? 'Закрыть поиск' : 'Close search';
  String get clearSearch => isRu ? 'Стереть запрос' : 'Clear search';
  String get feedNothingFound =>
      isRu ? 'Записи не найдены' : 'No records found';
  String get appTitle => 'Ежедневник V2';
  String get feed => isRu ? 'Лента' : 'Feed';
  String get monthlyRecurring => isRu ? 'Каждый месяц' : 'Every month';
  String get yearlyRecurring => isRu ? 'Каждый год' : 'Every year';
  String get feedFilter => isRu ? 'Фильтр' : 'Filter';
  String get previousPeriod => isRu ? 'Предыдущий период' : 'Previous period';
  String get nextPeriod => isRu ? 'Следующий период' : 'Next period';
  String get backToToday => isRu ? 'Вернуться к сегодня' : 'Back to today';
  String get allRecords => isRu ? 'Все записи' : 'All records';
  String get oneDay => isRu ? 'День' : 'Day';
  String get allDates => isRu ? 'Все даты' : 'All dates';
  String get activeRecords => isRu ? 'Активные' : 'Active';
  String get completedRecords => isRu ? 'Выполненные' : 'Done';
  String get today => isRu ? 'Сегодня' : 'Today';
  String get yesterday => isRu ? 'Вчера' : 'Yesterday';

  String get previousMonth => isRu ? 'Предыдущий месяц' : 'Previous month';
  String get nextMonth => isRu ? 'Следующий месяц' : 'Next month';
  String get previousYear => isRu ? 'Предыдущий год' : 'Previous year';
  String get nextYear => isRu ? 'Следующий год' : 'Next year';
  String get calendar => isRu ? 'Календарь' : 'Calendar';
  String get emptySlot => isRu ? 'Место свободно' : 'Free slot';
  String get emptySlotHint => isRu
      ? 'Инструмент, который здесь стоял, убран. Место в панели осталось под следующий.'
      : 'The tool that lived here is gone. The slot is kept for the next one.';
  String get calculator => isRu ? 'Калькулятор' : 'Calculator';
  String get calculatorStandard => isRu ? 'Обычный' : 'Standard';
  String get calculatorScientific => isRu ? 'Инженерный' : 'Scientific';
  String get calculatorCopyResult =>
      isRu ? 'Копировать результат' : 'Copy result';
  String get calculatorBackspace => isRu ? 'Стереть' : 'Backspace';
  String get converterSpace => isRu ? 'Пробел' : 'Space';
  String get calculatorIncomplete => '';
  String calculatorError(String code) => switch (code) {
        'divisionByZero' => isRu ? 'Деление на ноль' : 'Cannot divide by zero',
        'domain' => isRu ? 'Недопустимое значение' : 'Invalid value',
        'factorialTooLarge' =>
          isRu ? 'Слишком большой факториал' : 'Factorial is too large',
        _ => isRu ? 'Ошибка в выражении' : 'Invalid expression',
      };
  String get finance => isRu ? 'Финансы' : 'Finances';
  String get financeEmptyMonth =>
      isRu ? 'За этот месяц записей нет' : 'No entries this month';
  String get converter => isRu ? 'Конвертер' : 'Converter';
  String get plumbing => isRu ? 'Сантехника' : 'Plumbing';
  String get savedCalculations =>
      isRu ? 'Сохранённые расчёты' : 'Saved calculations';
  String get saveCalculation => isRu ? 'Сохранить расчёт' : 'Save calculation';
  String get calculationName => isRu ? 'Название расчёта' : 'Calculation name';
  String get noSavedCalculations =>
      isRu ? 'Сохранённых расчётов пока нет' : 'No saved calculations yet';
  String get result => isRu ? 'Результат' : 'Result';
  String get from => isRu ? 'Из' : 'From';
  String get to => isRu ? 'В' : 'To';
  String get value => isRu ? 'Значение' : 'Value';
  String get source => isRu ? 'Источник' : 'Source';
  String get scope => isRu ? 'Область применения' : 'Scope';
  String get invalidNumber =>
      isRu ? 'Введите корректное число' : 'Enter a valid number';
  String get example => isRu ? 'Пример' : 'Example';

  // Величины конвертера: по одному слову на величину, и это слово живёт
  // здесь, а не в таблице единиц.
  String get length => isRu ? 'Длина' : 'Length';
  String get area => isRu ? 'Площадь' : 'Area';
  String get volume => isRu ? 'Объём' : 'Volume';
  String get mass => isRu ? 'Масса' : 'Mass';
  String get temperature => isRu ? 'Температура' : 'Temperature';
  String get pressure => isRu ? 'Давление' : 'Pressure';
  String get speed => isRu ? 'Скорость' : 'Speed';
  String get flow => isRu ? 'Расход' : 'Flow';
  String get power => isRu ? 'Мощность' : 'Power';
  String get energy => isRu ? 'Энергия' : 'Energy';
  String get dataSize => isRu ? 'Объём данных' : 'Data size';
  String get resistance => isRu ? 'Сопротивление' : 'Resistance';
  String get frequency => isRu ? 'Частота' : 'Frequency';
  String get angle => isRu ? 'Угол' : 'Angle';
  String get torque => isRu ? 'Момент силы' : 'Torque';
  String get density => isRu ? 'Плотность' : 'Density';

  String get voltage => isRu ? 'Напряжение' : 'Voltage';
  String get current => isRu ? 'Ток' : 'Current';

  String get width => isRu ? 'Ширина' : 'Width';
  String get height => isRu ? 'Высота' : 'Height';
  String get income => isRu ? 'Доход' : 'Income';
  String get expenses => isRu ? 'Расходы' : 'Expenses';
  String get expense => isRu ? 'Расход' : 'Expense';
  String get balance => isRu ? 'Остаток' : 'Balance';
  String get currency => isRu ? 'Валюта' : 'Currency';
  String get amount => isRu ? 'Сумма' : 'Amount';
  String get currencyConverter =>
      isRu ? 'Конвертер валют' : 'Currency converter';
  String get swapCurrencies => isRu ? 'Поменять местами' : 'Swap';
  String get syncWithSource =>
      isRu ? 'Синхронизировать с источником' : 'Sync with the source';
  String ratesAsOf(String date) =>
      isRu ? 'Курс ЦБ РФ на $date' : 'Bank of Russia rate for $date';
  String get ratesNotLoaded => isRu
      ? 'Курсы ещё не загружены — нужен интернет'
      : 'Rates are not loaded yet — the internet is needed';
  String get category => isRu ? 'Категория' : 'Category';
  String get financeDescription => isRu ? 'Описание' : 'Description';
  String get operationDate => isRu ? 'Дата операции' : 'Operation date';
  String get editOperation => isRu ? 'Изменить операцию' : 'Edit operation';
  String get addIncome => isRu ? 'Добавить доход' : 'Add income';
  String get addExpense => isRu ? 'Добавить расход' : 'Add expense';
  String get deleteOperationQuestion =>
      isRu ? 'Удалить эту операцию?' : 'Delete this operation?';
  List<String> get defaultIncomeCategories => isRu
      ? const [
          'Зарплата',
          'Аванс',
          'Подработка',
          'Начальный остаток',
          'Подарок',
          'Возврат',
          'Продажа',
          'Проценты',
          'Другое'
        ]
      : const [
          'Salary',
          'Advance',
          'Side job',
          'Opening balance',
          'Gift',
          'Refund',
          'Sale',
          'Interest',
          'Other'
        ];
  List<String> get defaultExpenseCategories => isRu
      ? const [
          'Продукты',
          'Жильё',
          'Транспорт',
          'Здоровье',
          'Связь и интернет',
          'Одежда',
          'Образование',
          'Развлечения',
          'Подписки',
          'Подарки',
          'Налоги',
          'Другое'
        ]
      : const [
          'Groceries',
          'Housing',
          'Transport',
          'Health',
          'Phone and internet',
          'Clothing',
          'Education',
          'Entertainment',
          'Subscriptions',
          'Gifts',
          'Taxes',
          'Other'
        ];

  /// Всплывающая подпись у кнопки подсказки — одна на все страницы.
  String get pageHintTooltip =>
      isRu ? 'Что здесь можно' : 'What you can do here';

  String get feedPageHint => isRu
      ? 'Лента открывается на одном дне, «Все записи» в фильтре показывают все '
          'даты. Долгое нажатие на листок открывает меню, а если его понести, '
          'он переедет на другой день.'
      : 'The feed opens on one day, All records in the filter covers all '
          'dates. A long press opens a menu, carrying a note moves it to '
          'another day.';

  String addRecordOn(String day) =>
      isRu ? 'Добавить запись на $day' : 'Add a record for $day';

  String get dayPageHint => isRu
      ? 'Нажмите «+», чтобы добавить запись на этот день без указания времени. '
          'Чтобы задать время, коснитесь шкалы и потяните за флажки. '
          'Для ночной смены протяните нижний флажок за полночь. '
          'Нажмите на лист, чтобы написать текст.'
      : 'Tap + to add a record for this day without a time. '
          'Tap the timeline and drag the handles to set a time. '
          'Drag the bottom handle past midnight for an overnight event. '
          'Tap the sheet to write.';

  String get overnightStart => isRu ? 'Начало' : 'Start';
  String get overnightContinuation => isRu ? 'Продолжение' : 'Continued';
  String get nextCalendarDay => isRu ? 'Следующий день' : 'Next day';

  String get recordPageHint => isRu
      ? 'Запись сохраняется сама, отдельной кнопки нет. Кнопки внизу добавляют '
          'фотографии и голосовые заметки, значок повтора вверху делает запись '
          'повторяющейся.'
      : 'The record saves itself; there is no save button. The buttons below '
          'add photographs and voice notes, and the repeat icon above makes '
          'the record recurring.';

  String get archivePageHint => isRu
      ? 'Нажмите стрелку на карточке, чтобы вернуть запись в её день или в записки.'
      : 'Tap the arrow on a card to restore it to its day or to Notes.';

  String get accountsPageHint => isRu
      ? 'Нажмите на карточку, чтобы открыть логин и пароль, а на букву — чтобы '
          'выбрать цвет. С включённым PIN аккаунты хранятся зашифрованными.'
      : 'Tap a card to open the login and password, or its letter to pick a '
          'color. With a PIN set, accounts are stored encrypted.';

  String get settingsPageHint => isRu
      ? 'Здесь меняются язык, шрифт записей и показ праздников. Отсюда же '
          'открываются PIN и архив записей.'
      : 'Language, the record font and holiday display are set here. The PIN '
          'and the archive open from here too.';

  String get securityPageHint => isRu
      ? 'PIN шифрует записи, аккаунты и вложения на этом устройстве. Биометрия '
          'работает только вместе с ним и заменяет ввод кода.'
      : 'The PIN encrypts records, accounts and attachments on this device. '
          'Biometrics work only alongside it and replace typing the code.';

  String get syncPageHint => isRu
      ? 'Записи и вложения ездят между устройствами через аккаунт Google '
          'зашифрованными. Пароль синхронизации отличается от PIN и известен '
          'только вам.'
      : 'Records and attachments travel between devices through a Google '
          'account, encrypted. The synchronization password differs from the '
          'PIN and is known only to you.';

  String get themePageHint => isRu
      ? 'Нажмите на образец и подберите ему цвет, яркость и прозрачность. '
          'У каждой темы цвета свои, и график смен здесь появится, когда он '
          'заведён.'
      : 'Tap a sample and set its colour, brightness and opacity. Each theme '
          'keeps its own colours, and a shift schedule appears here once it '
          'exists.';

  String get backupPageHint => isRu
      ? 'Копия дневника сохраняется в ZIP-файле под паролем. Для восстановления понадобятся и файл, и пароль.'
      : 'Your diary is saved in a password-protected ZIP file. You need both the file and the password to restore it.';

  String get shiftsPageHint => isRu
      ? 'Графики смен красят дни в календаре и могут будить будильником. '
          'Выключенный график остаётся в списке, но дни красить перестаёт.'
      : 'Shift schedules colour days in the calendar and can raise an alarm. '
          'A disabled schedule stays in the list but stops colouring days.';

  String get holidayPageHint => isRu
      ? 'Здесь описан праздник выбранного дня. Показ праздников и '
          'международных дней включается в настройках.'
      : 'This describes the holiday of the chosen day. Holidays and '
          'international days are switched on in settings.';

  String get calculatorPageHint => isRu
      ? 'Обычный режим считает выражение целиком и показывает ответ сразу, без '
          '«равно». Инженерный добавляет функции, а «2nd» переключает клавиши '
          'на вторые значения.'
      : 'The standard mode evaluates the whole expression and shows the answer '
          'as you type. The scientific one adds functions, and “2nd” switches '
          'the keys to their second meaning.';

  String get financePageHint => isRu
      ? 'Плюс и минус над графами записывают доход и расход, а нажатие на '
          'запись открывает её: там её правят и удаляют. «Лимит» выделяет '
          'сумму, например на поездку, и показывает, сколько от неё осталось.'
      : 'Plus and minus above the columns record income and expenses, and '
          'tapping an entry opens it to edit or delete. “Budget” sets money '
          'aside, for a trip perhaps, and shows how much of it is left.';

  String get converterPageHint => isRu
      ? 'Набирайте в любую из двух строк: коснитесь её, и у неё загорится '
          'указатель. Клавиша справа от строки меняет единицу.'
      : 'Type into either line: tap it and its pointer lights up. '
          'The key next to a line changes its unit.';

  String get calendarPageHint => isRu
      ? 'Чтобы добавить запись, откройте любую дату, даже прошедшую, и нажмите «+». '
          'Зелёная точка отмечает закупку, название месяца открывает производственный '
          'календарь, а щипок двумя пальцами — обзор года.'
      : 'Open any date, even a past one, and tap + to add a record. '
          'A green dot marks a shopping trip, the month name opens working-day '
          'totals and pinching shows the whole year.';
  String get accounts => isRu ? 'Аккаунты' : 'Accounts';
  String get account => isRu ? 'Аккаунт' : 'Account';
  String get accountColor => isRu ? 'Цвет карточки' : 'Card color';
  String get addAccount => isRu ? 'Добавить аккаунт' : 'Add account';
  String get deleteAccountQuestion =>
      isRu ? 'Удалить этот аккаунт?' : 'Delete this account?';
  String get editAccount => isRu ? 'Редактировать аккаунт' : 'Edit account';
  String get serviceName => isRu ? 'Сервис' : 'Service';
  String get login => isRu ? 'Логин' : 'Login';
  String get password => isRu ? 'Пароль' : 'Password';
  String get email => 'Email';
  String get website => isRu ? 'Сайт' : 'Website';
  String get note => isRu ? 'Заметка' : 'Note';
  String get copyPassword => isRu ? 'Скопировать пароль' : 'Copy password';
  String get passwordCopied => isRu ? 'Пароль скопирован' : 'Password copied';
  String get copyLogin => isRu ? 'Скопировать логин' : 'Copy login';
  String get loginCopied => isRu ? 'Логин скопирован' : 'Login copied';
  String get copyEmail => isRu ? 'Скопировать почту' : 'Copy email';
  String get emailCopied => isRu ? 'Почта скопирована' : 'Email copied';
  String get copyWebsite => isRu ? 'Скопировать сайт' : 'Copy website';
  String get websiteCopied => isRu ? 'Сайт скопирован' : 'Website copied';
  String get copyNote => isRu ? 'Скопировать заметку' : 'Copy note';
  String get noteCopied => isRu ? 'Заметка скопирована' : 'Note copied';
  String get add => isRu ? 'Добавить' : 'Add';
  String get notes => isRu ? 'Записки' : 'Notes';
  String get noteCard => isRu ? 'Записка' : 'Note';
  String get newNote => isRu ? 'Новая записка' : 'New note';
  String get moveToDay =>
      isRu ? 'Перенести на другой день' : 'Move to another day';
  String get notesPageHint => isRu
      ? 'Плюс внизу заводит новую записку, нажатие открывает её. Квадратик в '
          'углу отмечает выполненной, долгое нажатие открывает меню.'
      : 'The plus adds a note and a tap opens it. The box in the corner marks '
          'it done, a long press opens the menu.';
  String get people => isRu ? 'Люди' : 'People';
  String get projects => isRu ? 'Проекты' : 'Projects';
  String get memoryArchive => isRu ? 'Архив памяти' : 'Memory archive';
  String get backup => isRu ? 'Резервная копия' : 'Backup';
  String get synchronization => isRu ? 'Синхронизация' : 'Synchronization';
  String get synchronizationSubtitle => isRu
      ? 'Android и Windows · сквозное шифрование'
      : 'Android and Windows · end-to-end encrypted';
  String get syncNotConfigured => isRu
      ? 'Облачная синхронизация ещё не подключена к проекту Supabase.'
      : 'Cloud synchronization is not connected to a Supabase project yet.';
  String get syncNotConfiguredHint => isRu
      ? 'Добавьте публичные SUPABASE_URL и SUPABASE_PUBLISHABLE_KEY при сборке приложения.'
      : 'Add the public SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY when building the app.';
  String get syncSignIn => isRu ? 'Войти' : 'Sign in';
  String get syncContinueWithGoogle =>
      isRu ? 'Продолжить с Google' : 'Continue with Google';
  String get syncVaultPassword =>
      isRu ? 'Пароль синхронизации' : 'Synchronization password';
  String get syncVaultPasswordHint => isRu
      ? 'Защищает общий ключ. Supabase его не получает.'
      : 'Protects the shared key. Supabase never receives it.';
  String get syncRepeatVaultPassword => isRu
      ? 'Повторите пароль синхронизации'
      : 'Repeat synchronization password';
  String get syncConnect => isRu ? 'Подключить' : 'Connect';
  String get syncNow => isRu ? 'Синхронизировать сейчас' : 'Sync now';
  String get syncSignOut => isRu ? 'Выйти из аккаунта' : 'Sign out';
  String get syncReady =>
      isRu ? 'Синхронизация включена' : 'Synchronization enabled';
  String get syncInProgress => isRu ? 'Синхронизация…' : 'Synchronizing…';
  String get syncNever => isRu ? 'Ещё не выполнялась' : 'Not synchronized yet';
  String get syncFiles => isRu ? 'файлы' : 'files';
  String syncFilesLeft(int count) =>
      isRu ? 'не доехало: $count' : 'not delivered: $count';
  String get syncNewVault => isRu
      ? 'Создайте пароль синхронизации. Он может отличаться от PIN.'
      : 'Create a synchronization password. It may differ from your PIN.';
  String get syncExistingVault => isRu
      ? 'Введите пароль синхронизации, созданный на другом устройстве.'
      : 'Enter the synchronization password created on another device.';
  String get syncRecoveryCode =>
      isRu ? 'Аварийный код восстановления' : 'Emergency recovery code';
  String get syncUseRecoveryCode =>
      isRu ? 'Использовать аварийный код' : 'Use recovery code';
  String get syncUsePassword => isRu ? 'Использовать пароль' : 'Use password';
  String get syncRecoveryWarning => isRu
      ? 'Сохраните этот код вне приложения. Он показывается только при создании хранилища.'
      : 'Save this code outside the app. It is shown only when the vault is created.';

  String syncErrorMessage(String rawError) {
    final error = rawError.toLowerCase();
    if (error.contains('invalid login credentials') ||
        error.contains('invalid_credentials')) {
      return isRu
          ? 'Неверный email или пароль.'
          : 'Incorrect email or password.';
    }
    if (error.contains('email not confirmed') ||
        error.contains('email_not_confirmed')) {
      return isRu
          ? 'Сначала подтвердите адрес по ссылке в письме.'
          : 'Confirm the address using the link in the email first.';
    }
    if (error.contains('incorrect synchronization password')) {
      return isRu
          ? 'Неверный пароль синхронизации. Нужен пароль, созданный на первом устройстве, а не PIN.'
          : 'Incorrect synchronization password. Use the password created on the first device, not the PIN.';
    }
    if (error.contains('user already registered') ||
        error.contains('user_already_exists')) {
      return isRu
          ? 'Аккаунт уже существует. Переключитесь на вход.'
          : 'The account already exists. Switch to sign in.';
    }
    if (error.contains('email address not authorized') ||
        error.contains('email_address_not_authorized')) {
      return isRu
          ? 'Отправка писем для этого адреса пока не настроена. Используйте Google-вход.'
          : 'Email delivery is not configured for this address yet. Use Google sign-in.';
    }
    if (error.contains('rate limit') ||
        error.contains('over_email_send_rate_limit') ||
        error.contains('after 60 seconds')) {
      return isRu
          ? 'Слишком много запросов. Подождите минуту и попробуйте снова.'
          : 'Too many requests. Wait a minute and try again.';
    }
    if (error.contains('timeoutexception')) {
      return isRu
          ? 'Сервер не ответил вовремя. Проверьте интернет и повторите синхронизацию.'
          : 'The server did not respond in time. Check your connection and retry synchronization.';
    }
    if (error.contains('socketexception') ||
        error.contains('failed host lookup') ||
        error.contains('network')) {
      return isRu
          ? 'Нет соединения с сервером. Проверьте интернет.'
          : 'Could not reach the server. Check your connection.';
    }
    return isRu
        ? 'Не удалось выполнить операцию. Попробуйте ещё раз.'
        : 'The operation could not be completed. Try again.';
  }

  String get exportBackup =>
      isRu ? 'Сохранить резервную копию' : 'Export backup';
  String get importBackup => isRu ? 'Восстановить из копии' : 'Import backup';
  String get backupCreated =>
      isRu ? 'Резервная копия сохранена' : 'Backup saved';
  String get backupDownloadTitle =>
      isRu ? 'Архив скачался?' : 'Did the backup download?';
  String checkBrowserDownloads(String fileName) => isRu
      ? 'Проверьте загрузки браузера. Имя файла — $fileName'
      : 'Check your browser downloads for $fileName';
  String get backupDownloadConfirmed =>
      isRu ? 'Файл на месте' : 'I have the file';
  String get backupDownloadDismiss => isRu ? 'Не вижу файла' : 'File not found';
  String get backupDateNotSaved => isRu
      ? 'Архив сохранён. Не удалось запомнить дату копии.'
      : 'Backup saved. Could not record the backup date.';
  String get backupSavedToDownloads =>
      isRu ? 'Архив сохранён в папку Загрузки' : 'Archive saved to Downloads';
  String get backupRestored =>
      isRu ? 'Резервная копия восстановлена' : 'Backup restored';
  String get backupPassword =>
      isRu ? 'Пароль резервной копии' : 'Backup password';
  String get repeatBackupPassword =>
      isRu ? 'Повторите пароль' : 'Repeat password';
  String get backupPasswordsDoNotMatch =>
      isRu ? 'Пароли не совпадают' : 'Passwords do not match';
  String get createBackupPassword =>
      isRu ? 'Придумайте пароль для архива' : 'Create backup password';
  String get enterBackupPassword =>
      isRu ? 'Введите пароль архива' : 'Enter backup password';
  String get backupPasswordHint => isRu
      ? 'Этот пароль понадобится для восстановления'
      : 'This password is required to restore';
  String get restoreBackupQuestion => isRu ? 'Что в копии' : 'Backup contents';
  String get restoreBackupWarning => isRu
      ? 'Эти данные заменят весь дневник на устройстве, включая архив и финансы. Разделы, которых нет в копии, станут пустыми.'
      : 'This will replace the entire diary on this device, including the archive and finances. Sections missing from the backup will be cleared.';
  String get emptyBackupWarning => isRu
      ? 'В этой копии нет записей или других данных. Восстановление очистит дневник на устройстве.'
      : 'This backup has no entries or other data. Restoring it will clear this diary.';
  String get backupConfirmEmpty =>
      isRu ? 'Я хочу очистить дневник' : 'I want to clear the diary';
  String get replaceDiary => isRu ? 'Заменить' : 'Replace';
  String get backupRemoved => isRu
      ? 'При замене удалятся данные, которых нет в копии'
      : 'Replacing the diary will remove these items missing from the backup';
  String get backupConfirmRemoval =>
      isRu ? 'Я хочу удалить эти данные' : 'I agree to remove these items';
  String get backupConfirmMissingMedia => isRu
      ? 'Восстановить без недостающих вложений'
      : 'Restore without the missing attachments';
  String get backupDiaryChanged => isRu
      ? 'Дневник изменился. Замена отменена. Откройте копию ещё раз.'
      : 'The diary changed. Nothing was replaced. Open the backup again.';
  String get backupExceptions =>
      isRu ? 'Изменённые повторы' : 'Changed occurrences';
  String get backupHidden => isRu ? 'Скрытые заготовки' : 'Hidden templates';
  String get backupRecurring => isRu ? 'Повторы' : 'Recurring series';
  String get backupAttachments => isRu ? 'Вложения' : 'Attachments';
  String get backupMissingAttachments => isRu
      ? 'Часть вложений отсутствует в файле копии.'
      : 'Some attachments are missing from the backup.';
  String get invalidBackupFile => isRu
      ? 'Копия повреждена или имеет неизвестный формат. Выберите другой файл.'
      : 'This backup is damaged or unsupported. Choose another file.';
  String get invalidBackupPassword => isRu
      ? 'Проверьте пароль. Если он верный, архив может быть повреждён.'
      : 'Check the password. If it is correct, the archive may be damaged.';
  String get backupMediaKeyRequired => isRu
      ? 'Вложения защищены ключом прежнего устройства. Создайте на нём новую копию в обновлённом приложении.'
      : 'Attachments need the original device key. Update the app on that device and create a new backup.';
  String get backupMediaConflict => isRu
      ? 'У разных вложений одно имя. Восстановление отменено. Существующие файлы сохранены.'
      : 'Different attachments have the same name. Restore cancelled. Existing files are unchanged.';
  String get backupMediaUnsupported => isRu
      ? 'Копию с файлами можно восстановить в приложении на телефоне или компьютере.'
      : 'Restore backups with attachments in the mobile or desktop app.';
  String get restoreInterrupted =>
      isRu ? 'Восстановление прервалось' : 'Restore interrupted';
  String get backupRollbackFailed => isRu
      ? 'Дневник и синхронизация временно закрыты. Проверьте свободное место и нажмите «Повторить», чтобы проверить записи. Сохраните файл копии.'
      : 'Your diary and sync are temporarily locked. Check available storage and tap Retry to verify your entries. Keep your backup file.';
  String get backupRestoreFailed => isRu
      ? 'Не удалось восстановить данные. Проверьте свободное место и файл копии.'
      : 'Could not restore the diary. Check the backup and available storage.';
  String get backupCreateFailed =>
      isRu ? 'Не удалось создать резервную копию' : 'Could not create backup';
  String get showPassword => isRu ? 'Показать пароль' : 'Show password';
  String get hidePassword => isRu ? 'Скрыть пароль' : 'Hide password';
  String get archive => isRu ? 'Архив' : 'Archive';
  String get archiveRecord => isRu ? 'Скрыть в архив' : 'Archive record';
  String get restoreRecord =>
      isRu ? 'Вернуть из архива' : 'Restore from archive';
  String get settings => isRu ? 'Настройки' : 'Settings';
  String get title => isRu ? 'Название' : 'Title';
  String get recordType => isRu ? 'Тип записи' : 'Record type';
  String get formatBold => isRu ? 'Жирный' : 'Bold';
  String get formatItalic => isRu ? 'Курсив' : 'Italic';
  String get formatUnderline => isRu ? 'Подчёркнутый' : 'Underline';
  String get formatStrike => isRu ? 'Зачёркнутый' : 'Strikethrough';
  String get formatColor => isRu ? 'Цвет' : 'Colour';
  String get formatSize => isRu ? 'Размер' : 'Size';
  String get formatFont => isRu ? 'Шрифт' : 'Font';
  String get formatClear => isRu ? 'Убрать оформление' : 'Clear formatting';
  String get formatDefault => isRu ? 'Как у записи' : 'Default';
  String get formatHue => isRu ? 'Оттенок' : 'Hue';
  String get formatSaturation => isRu ? 'Насыщенность' : 'Saturation';
  String get formatSmall => isRu ? 'Мелкий' : 'Small';
  String get formatNormal => isRu ? 'Обычный' : 'Normal';
  String get formatLarge => isRu ? 'Крупный' : 'Large';
  String get formatHuge => isRu ? 'Заголовок' : 'Heading';
  String get description => isRu ? 'Запись' : 'Record';
  String get tapToWrite => isRu ? 'Нажмите, чтобы записать' : 'Tap to write';
  String get date => isRu ? 'Дата' : 'Date';
  String get time => isRu ? 'Время' : 'Time';
  String get timeNotSet => isRu ? 'Без времени' : 'No time';
  String get timeAndReminder =>
      isRu ? 'Время и напоминание' : 'Time and reminder';
  String get soundNotification =>
      isRu ? 'Звуковое уведомление' : 'Sound notification';
  String get systemAlarmSound =>
      isRu ? 'Системная мелодия' : 'System alarm sound';
  String get chooseSound => isRu ? 'Выбрать мелодию' : 'Choose sound';
  String get soundPickerUnavailable => isRu
      ? 'Не удалось открыть выбор мелодии. Будет использован системный звук.'
      : 'Cannot open the sound picker. The system sound will be used.';
  String get useSystemSound => isRu ? 'Системный звук' : 'Use system sound';
  String get reminderPermissionRequired => isRu
      ? 'Разрешите уведомления и точные события в настройках Android.'
      : 'Allow notifications and exact alarms in Android settings.';
  String get reminderFutureRequired => isRu
      ? 'Для напоминания выберите будущее время.'
      : 'Choose a future time for the reminder.';
  String get androidOnlyReminder => isRu
      ? 'Звуковые напоминания доступны на Android.'
      : 'Sound reminders are available on Android.';
  String get ready => isRu ? 'Готово' : 'Done';
  String get save => isRu ? 'Сохранить' : 'Save';
  String get noDate => isRu ? 'Без даты' : 'No date';
  String get saved => isRu ? 'Сохранено' : 'Saved';
  String get voice => isRu ? 'Голос' : 'Voice';
  String get stopRecording => isRu ? 'Остановить' : 'Stop';
  String get play => isRu ? 'Воспроизвести' : 'Play';
  String get delete => isRu ? 'Удалить' : 'Delete';
  String get cancel => isRu ? 'Отмена' : 'Cancel';
  String get completed => isRu ? 'Выполнено' : 'Done';
  String get markDone => isRu ? 'Отметить выполненным' : 'Mark done';
  String get markActive => isRu ? 'Вернуть в работу' : 'Mark active';
  String get recordNotFound => isRu ? 'Запись не найдена' : 'Record not found';
  String get deleteRecordQuestion =>
      isRu ? 'Удалить эту запись?' : 'Delete this record?';
  String get addImage => isRu ? 'Добавить фото' : 'Add image';
  String get gallery => isRu ? 'Галерея' : 'Gallery';
  String get camera => isRu ? 'Камера' : 'Camera';
  String get saving => isRu ? 'Сохраняю' : 'Saving';
  String get saveFailed => isRu ? 'Ошибка сохранения' : 'Save failed';
  String get loadFailed => isRu ? 'Не удалось загрузить данные' : 'Load failed';
  String get photo => isRu ? 'Фото' : 'Photo';
  String get voiceMessage => isRu ? 'Голосовое сообщение' : 'Voice message';
  String get recordingNow => isRu ? 'Идёт запись' : 'Recording';
  String get pinSecurity => isRu ? 'PIN и биометрия' : 'PIN and biometrics';
  String get shiftSchedules => isRu ? 'Графики смен' : 'Shift schedules';
  String get addShiftSchedule => isRu ? 'Добавить график' : 'Add schedule';
  String get editShiftSchedule =>
      isRu ? 'Редактировать график' : 'Edit schedule';
  String get organization => isRu ? 'Организация' : 'Organization';
  String get startDate => isRu ? 'Дата начала' : 'Start date';
  String get workDays => isRu ? 'Рабочих дней' : 'Work days';
  String get restDays => isRu ? 'Выходных дней' : 'Rest days';
  String get customSchedule => isRu ? 'Свой' : 'Custom';
  String get shiftAlarm => isRu ? 'Будильник' : 'Alarm';
  String get scheduleSettings => isRu ? 'График' : 'Schedule';
  String get reminders => isRu ? 'Напоминания' : 'Reminders';
  String get vacations => isRu ? 'Отпуска' : 'Vacations';
  String get vacation => isRu ? 'Отпуск' : 'Vacation';
  String get addVacation => isRu ? 'Добавить отпуск' : 'Add vacation';
  String get noVacations => isRu
      ? 'Отпуска для этого графика не указаны'
      : 'No vacations for this schedule';
  String get vacationStartDate =>
      isRu ? 'Первый день отпуска' : 'First vacation day';
  String get vacationDuration =>
      isRu ? 'Количество календарных дней' : 'Calendar days';
  String get vacationInvalidDuration => isRu
      ? 'Укажите количество дней больше нуля'
      : 'Enter a number of days greater than zero';
  String get vacationOverlap => isRu
      ? 'Этот период пересекается с другим отпуском'
      : 'This period overlaps another vacation';
  String vacationDays(int count) => isRu ? '$count дн.' : '$count days';
  String moreVacations(int count) => isRu ? 'ещё $count' : '$count more';
  String shiftAlarmNumber(int number) =>
      isRu ? 'Будильник $number' : 'Alarm $number';
  String get nextDayShiftAlarm =>
      isRu ? 'Будильник 2 · после смены' : 'Alarm 2 · after shift';

  /// Время будильника, который звонит на следующий день после смены.
  String nextDayAlarmAt(String time) => isRu ? '+1 д. $time' : '+1 d. $time';
  String get systemMelody => isRu ? 'Системная мелодия' : 'System melody';
  String get chooseAudioFile =>
      isRu ? 'Выбрать аудиофайл' : 'Choose audio file';
  String get chooseAudioFileSubtitle =>
      isRu ? 'Открыть проводник телефона' : 'Open the device file browser';
  String get shiftAlarmSubtitle => isRu
      ? 'Сработает в начале каждого рабочего дня'
      : 'Rings at the start of every work day';
  String get nextDayShiftAlarmSubtitle => isRu
      ? 'Сработает утром следующего дня после суточной смены'
      : 'Rings the next morning after a 24-hour shift';
  String get enabled => isRu ? 'Включен' : 'Enabled';
  String get disabled => isRu ? 'Выключен' : 'Disabled';
  String get noShiftSchedules =>
      isRu ? 'Графиков пока нет' : 'No schedules yet';
  String get deleteShiftScheduleQuestion =>
      isRu ? 'Удалить этот график?' : 'Delete this schedule?';
  String get language => isRu ? 'Язык' : 'Language';
  String get appearance => isRu ? 'Оформление' : 'Appearance';
  String get unlock => isRu ? 'Открыть' : 'Unlock';
  String get setupPinTitle =>
      isRu ? 'Создайте PIN для защиты данных' : 'Create a PIN to protect data';
  String get setupPinSubtitle => isRu
      ? 'PIN будет шифровать записи, аккаунты и настройки.'
      : 'PIN encrypts records, accounts, and settings.';
  String get createPin => isRu ? 'Создать PIN' : 'Create PIN';
  String get enableBiometricsQuestion =>
      isRu ? 'Включить вход по биометрии?' : 'Enable biometric unlock?';
  String get maybeLater => isRu ? 'Позже' : 'Later';
  String get unlockWithPin => isRu ? 'Войти по PIN' : 'Unlock with PIN';
  String get enableBiometrics => isRu ? 'Включить' : 'Enable';
  String get confirmSignIn => isRu ? 'Подтвердите вход' : 'Confirm sign-in';
  String get touchSensor => isRu ? 'Приложите палец' : 'Touch the sensor';
  String get fingerprintSignIn =>
      isRu ? 'Вход по отпечатку' : 'Fingerprint sign-in';
  String get biometricSignIn =>
      isRu ? 'Вход по биометрии' : 'Biometric sign-in';
  String get signInNotConfirmed =>
      isRu ? 'Вход не подтверждён' : 'Sign-in not confirmed';
  String get biometrics => isRu ? 'Биометрия' : 'Biometrics';
  String get pinStatus => isRu ? 'PIN' : 'PIN';
  String get enablePin => isRu ? 'Включить PIN' : 'Enable PIN';
  String get changePin => isRu ? 'Сменить PIN' : 'Change PIN';
  String get disablePin => isRu ? 'Отключить PIN' : 'Disable PIN';
  String get enterPin => isRu ? 'Введите PIN' : 'Enter your PIN';
  String get securityChangeFailed => isRu
      ? 'Не удалось изменить защиту. Проверьте свободное место и повторите попытку.'
      : 'Could not update security. Check available space and try again.';
  String get currentPin => isRu ? 'Текущий PIN' : 'Current PIN';
  String get pinDisabled => isRu ? 'PIN отключен' : 'PIN disabled';
  String get disablePinWarning => isRu
      ? 'Данные будут расшифрованы и останутся доступными без PIN.'
      : 'Data will be decrypted and remain available without PIN.';
  String get biometricsNeedsPin =>
      isRu ? 'Сначала включите PIN' : 'Enable PIN first';
  String get wrongPin => isRu ? 'Неверный PIN' : 'Wrong PIN';
  String get errorJournal => isRu ? 'Журнал ошибок' : 'Error log';
  String get errorJournalSubtitle =>
      isRu ? 'Сохранить файлом' : 'Save as a file';
  String get errorJournalEmpty =>
      isRu ? 'Ошибок не было — журнал пуст' : 'No errors — the log is empty';
  String get errorJournalSavedToDownloads => isRu
      ? 'Журнал ошибок сохранён в Загрузки'
      : 'Error log saved to Downloads';
  String get errorJournalSaved =>
      isRu ? 'Журнал ошибок сохранён' : 'Error log saved';
  String get errorJournalSaveFailed =>
      isRu ? 'Не удалось сохранить журнал' : 'Could not save the log';

  /// Ожидание после череды неверных PIN: «0:30», «12:05».
  String pinLockedFor(Duration wait) {
    final seconds = (wait.inMilliseconds / 1000).ceil();
    final clock =
        '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
    return isRu
        ? 'Слишком много неверных PIN. Повторите через $clock'
        : 'Too many wrong PINs. Try again in $clock';
  }

  String get biometricsUnavailable =>
      isRu ? 'Биометрия недоступна' : 'Biometrics unavailable';
  String get startupFailed =>
      isRu ? 'Не удалось открыть ежедневник' : 'Could not open the diary';
  String get startupRetryHint => isRu
      ? 'Проверьте, есть ли свободное место на устройстве, и попробуйте ещё раз.'
      : 'Check that your device has free space and try again.';
  String get secureStorageStartFailed => isRu
      ? 'Не удалось запустить защищённое хранилище'
      : 'Could not start secure storage';
  String get secureStorageStartFailedSubtitle => isRu
      ? 'Данные остаются защищёнными. Попробуйте запустить приложение ещё раз.'
      : 'Your data remains protected. Try starting the app again.';
  String get retry => isRu ? 'Повторить' : 'Retry';
  String get closeApp => isRu ? 'Закрыть приложение' : 'Close app';
  String get trayOpen => isRu ? 'Открыть' : 'Open';
  String get trayLock => isRu ? 'Заблокировать' : 'Lock';
  String get trayExit => isRu ? 'Выйти' : 'Exit';
  String get windowMinimize => isRu ? 'Свернуть' : 'Minimize';
  String get windowClose => isRu ? 'Закрыть' : 'Close';
  String get launchWithWindows =>
      isRu ? 'Запускать вместе с Windows' : 'Launch with Windows';
  String get launchWithWindowsFailed => isRu
      ? 'Не удалось изменить автозапуск Windows'
      : 'Could not update Windows startup';
  String get pinSaved => isRu ? 'PIN сохранен' : 'PIN saved';
}
