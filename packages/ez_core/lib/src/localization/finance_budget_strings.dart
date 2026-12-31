import 'app_strings.dart';

/// Лимиты в финансах и лист операции.
extension FinanceBudgetStrings on AppStrings {
  String get budgets => isRu ? 'Лимиты' : 'Budgets';
  String get budget => isRu ? 'Лимит' : 'Budget';
  String get budgetAdd => isRu ? 'Новый лимит' : 'New budget';
  String get budgetEdit => isRu ? 'Изменить лимит' : 'Edit budget';
  String get budgetDelete => isRu ? 'Удалить лимит' : 'Delete budget';
  String get budgetMenu => isRu ? 'Меню лимита' : 'Budget menu';
  String get budgetName => isRu ? 'На что' : 'What for';
  String get budgetNameHint => isRu ? 'Поездка в Сочи' : 'Trip to Rome';
  String get budgetNameRequired =>
      isRu ? 'Напишите, на что эта сумма' : 'Say what the money is for';
  String get budgetAmount => isRu ? 'Сколько выделить' : 'How much';
  String get budgetNone => isRu ? 'Без лимита' : 'No budget';
  String get budgetRemaining => isRu ? 'Осталось' : 'Left';
  String get budgetOverspent => isRu ? 'Перерасход' : 'Overspent';
  String get budgetSpent => isRu ? 'Потрачено' : 'Spent';
  String get budgetAllocated => isRu ? 'Выделено' : 'Budget';
  String get budgetReturned => isRu ? 'Вернулось' : 'Returned';
  String budgetSpentOf(String spent, String limit) =>
      isRu ? 'Потрачено $spent из $limit' : 'Spent $spent of $limit';
  String budgetReturnedBack(String amount) =>
      isRu ? 'Вернулось $amount' : 'Returned $amount';
  String get financeByCategory => isRu ? 'На что потрачено' : 'Where it went';
  String get budgetNoEntries => isRu ? 'Трат пока нет' : 'Nothing spent yet';
  String get budgetMissing =>
      isRu ? 'Этого лимита больше нет' : 'This budget no longer exists';
  String get budgetDeleteQuestion =>
      isRu ? 'Удалить лимит?' : 'Delete this budget?';
  String get budgetDeleteNote =>
      isRu ? 'Операции останутся в финансах.' : 'Its entries stay in finances.';

  String get financeEntryMissing =>
      isRu ? 'Этой операции уже нет' : 'This entry no longer exists';
  String get financeDescriptionHint =>
      isRu ? 'Можно добавить #тег' : 'You can add a #tag';
  String get financeAmountRequired =>
      isRu ? 'Введите сумму больше нуля' : 'Enter an amount above zero';
  String get financeCategoryRequired => isRu
      ? 'Выберите категорию или впишите свою'
      : 'Pick a category or type your own';

  /// Траты против прошлого месяца; [month] — номер того месяца, от 1 до 12.
  String financeLessSpending(String amount, int month) => isRu
      ? 'На $amount меньше, чем в ${_inMonth[month - 1]}'
      : 'Spending is $amount less than in ${_months[month - 1]}';
  String financeMoreSpending(String amount, int month) => isRu
      ? 'На $amount больше, чем в ${_inMonth[month - 1]}'
      : 'Spending is $amount more than in ${_months[month - 1]}';
  String financeSameSpending(int month) => isRu
      ? 'Столько же, сколько в ${_inMonth[month - 1]}'
      : 'Spending is the same as in ${_months[month - 1]}';
}

const _inMonth = [
  'январе',
  'феврале',
  'марте',
  'апреле',
  'мае',
  'июне',
  'июле',
  'августе',
  'сентябре',
  'октябре',
  'ноябре',
  'декабре',
];

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
