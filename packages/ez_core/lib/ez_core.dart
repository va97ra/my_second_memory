/// Инфраструктура, общая для всего приложения.
///
/// Здесь нет ни одной продуктовой сущности: только строки интерфейса, выбор
/// локали и последовательная очередь задач. Пакет ничего не знает ни о
/// записях, ни о хранилище.
library;

export 'src/async/sequential_task_queue.dart';
export 'src/format/clock_format.dart';
export 'src/format/currency_mark.dart';
export 'src/format/decimal_input.dart';
export 'src/format/inch_fraction.dart';
export 'src/localization/app_strings.dart';
export 'src/localization/currency_names.dart';
export 'src/localization/feed_strings.dart';
export 'src/localization/finance_budget_strings.dart';
export 'src/localization/finance_receipt_strings.dart';
export 'src/localization/money_strings.dart';
export 'src/localization/production_strings.dart';
export 'src/localization/russian_plural.dart';
export 'src/localization/search_strings.dart';
export 'src/localization/reminder_strings.dart';
export 'src/localization/settings_strings.dart';
export 'src/localization/shopping_strings.dart';
