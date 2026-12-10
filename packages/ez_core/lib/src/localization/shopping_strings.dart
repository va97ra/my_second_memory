import 'app_strings.dart';
import 'russian_plural.dart';

/// Строки закупок: вкладка, карточка закупки и её место в календаре.
extension ShoppingStrings on AppStrings {
  String get shopping => isRu ? 'Покупки' : 'Shopping';
  String get shoppingPageHint => isRu
      ? 'Закупки живут только здесь. У закупки есть день и примерное время: '
          'с ними она видна в календаре. Цену вписывают, когда купили, а '
          '«Подтвердить покупку» записывает сумму в расходы. Чек из меню «⋯» '
          'подтверждает покупку на сумму чека.'
      : 'Shopping trips live only here. A trip with a day and an approximate '
          'time shows in the calendar. Fill in prices once bought; '
          '“Confirm purchase” records the total as an expense. A receipt '
          'added from the “⋯” menu confirms it for the receipt total.';
  String get addShopping => isRu ? 'Новая закупка' : 'New shopping trip';
  String get shoppingDraftTitle =>
      isRu ? 'Предварительная закупка' : 'Planned purchases';
  String get shoppingGoodsTitle => isRu ? 'Товары' : 'Items';
  String get shoppingEditorMenu =>
      isRu ? 'Настройки закупки' : 'Shopping trip options';
  String get shoppingEmpty =>
      isRu ? 'Закупок пока нет' : 'No shopping trips yet';
  String get shoppingItemName => isRu ? 'Что купить' : 'What to buy';
  String get shoppingQuantity => isRu ? 'Количество' : 'Quantity';
  String get shoppingQuantityHint => isRu ? 'кол-во' : 'qty';
  String get shoppingQuantityInvalid =>
      isRu ? 'Укажите число больше нуля' : 'Enter a number above zero';
  String get shoppingTitleHint =>
      isRu ? 'Название, если нужно' : 'Name, if needed';
  String get shoppingAddHint => isRu ? 'Добавить…' : 'Add…';
  String get shoppingAddItems => isRu ? 'Добавить' : 'Add';
  String get shoppingManualHint => isRu ? 'Вписать своё…' : 'Type your own…';
  String shoppingAddNamed(String name) =>
      isRu ? 'Добавить «$name»' : 'Add “$name”';
  String get shoppingUnitPrice => isRu ? 'Цена за единицу' : 'Unit price';
  String get shoppingUnitPriceInvalid =>
      isRu ? 'Укажите цену больше нуля' : 'Enter a price above zero';
  String get shoppingClearReceiptAmount =>
      isRu ? 'Убрать сумму по чеку' : 'Clear receipt amount';
  String get shoppingNoDate => isRu ? 'Без даты' : 'No date';
  String get shoppingDateLabel => isRu ? 'Дата закупки' : 'Shopping date';
  String get shoppingTomorrow => isRu ? 'Завтра' : 'Tomorrow';
  String get shoppingPickDate => isRu ? 'Выбрать дату…' : 'Pick a date…';
  String get shoppingNoTime => isRu ? 'Без времени' : 'No time';
  String get shoppingTimeLabel => isRu ? 'Время закупки' : 'Shopping time';
  String get shoppingPickTime => isRu ? 'Выбрать время…' : 'Pick a time…';
  String get shoppingAhead => isRu ? 'Впереди' : 'Ahead';
  String get shoppingConfirmedSection => isRu ? 'Подтверждённые' : 'Confirmed';
  String get shoppingFrequent => isRu ? 'Часто берёшь' : 'You often buy';
  String shoppingTotalLabel([String amount = '']) =>
      (isRu ? 'Итого $amount' : 'Total $amount').trimRight();
  String get shoppingTotal => isRu ? 'Итоговая сумма' : 'Grand total';
  String get shoppingTotalByReceipt => isRu ? 'Сумма по чеку' : 'Receipt total';
  String get shoppingReceipt => isRu ? 'Чек' : 'Receipt';
  String get shoppingReceiptAdd => isRu ? 'Добавить чек' : 'Add receipt';
  String get shoppingReceiptReplace => isRu ? 'Другой чек' : 'Another receipt';
  String get shoppingReceiptRemove => isRu ? 'Убрать чек' : 'Remove receipt';
  String shoppingReceiptAttached(String amount) => isRu
      ? 'Чек на $amount, покупка подтверждена'
      : 'Receipt for $amount, purchase confirmed';
  String get shoppingReceiptElsewhere => isRu
      ? 'Этот чек уже приложен к другой закупке'
      : 'This receipt is already attached to another shopping trip';
  String shoppingBoughtOf(int bought, int total) =>
      isRu ? 'куплено $bought из $total' : '$bought of $total bought';
  String shoppingItemCount(int count) => isRu
      ? '$count ${russianPlural(count, 'позиция', 'позиции', 'позиций')}'
      : '$count ${count == 1 ? 'item' : 'items'}';
  String get shoppingConfirm =>
      isRu ? 'Подтвердить покупку' : 'Confirm purchase';
  String get shoppingReopen => isRu ? 'Вернуть в работу' : 'Reopen';
  String shoppingRemoveTemplateQuestion(String name) =>
      isRu ? 'Убрать «$name» из заготовок?' : 'Remove “$name” from presets?';
  String get shoppingRemoveTemplateNote => isRu
      ? 'Пропадёт из разделов на всех устройствах. Впишешь руками — вернётся.'
      : 'It disappears from sections on every device. Type it again to bring it back.';
  String get shoppingRename => isRu ? 'Переименовать' : 'Rename';
  String get shoppingSaved => isRu ? 'Сохранено' : 'Saved';
  String get shoppingRemoveItem => isRu ? 'Убрать из списка' : 'Remove';
  String get shoppingDelete =>
      isRu ? 'Удалить закупку' : 'Delete this shopping trip';
  String get deleteShoppingQuestion => '$shoppingDelete?';
  String get deleteConfirmedShoppingNote => isRu
      ? 'Её расход в финансах удалится вместе с ней.'
      : 'Its expense in finance is deleted with it.';

  /// Стартовый набор каталога: чтобы в первый день было из чего выбирать.
  /// Всё, что человек купит сам, добавляется к нему из закупок.
  List<({String id, String title, List<String> items})>
      get shoppingStarterCatalog => isRu ? _ruCatalog : _enCatalog;
}

const _ruCatalog = [
  (
    id: 'dairy',
    title: 'Молочное',
    items: [
      'Молоко',
      'Кефир',
      'Сметана',
      'Творог',
      'Масло сливочное',
      'Сыр',
      'Йогурт',
      'Яйца',
    ],
  ),
  (
    id: 'bread',
    title: 'Хлеб и крупы',
    items: [
      'Хлеб',
      'Батон',
      'Гречка',
      'Рис',
      'Макароны',
      'Овсянка',
      'Мука',
      'Сахар',
      'Соль',
    ],
  ),
  (
    id: 'produce',
    title: 'Овощи и фрукты',
    items: [
      'Картофель',
      'Лук',
      'Морковь',
      'Помидоры',
      'Огурцы',
      'Капуста',
      'Чеснок',
      'Яблоки',
      'Бананы',
      'Лимоны',
    ],
  ),
  (
    id: 'meat',
    title: 'Мясо и рыба',
    items: [
      'Курица',
      'Фарш',
      'Говядина',
      'Свинина',
      'Колбаса',
      'Сосиски',
      'Рыба',
    ],
  ),
  (
    id: 'pantry',
    title: 'Бакалея и напитки',
    items: [
      'Масло подсолнечное',
      'Чай',
      'Кофе',
      'Печенье',
      'Шоколад',
      'Вода',
      'Сок',
      'Консервы',
    ],
  ),
  (
    id: 'hygiene',
    title: 'Гигиена и косметика',
    items: [
      'Шампунь',
      'Гель для душа',
      'Мыло',
      'Зубная паста',
      'Зубная щётка',
      'Дезодорант',
      'Крем для рук',
      'Станки для бритья',
      'Ватные диски',
      'Прокладки',
    ],
  ),
  (
    id: 'household',
    title: 'Бытовое',
    items: [
      'Туалетная бумага',
      'Бумажные полотенца',
      'Средство для посуды',
      'Порошок',
      'Губки',
      'Пакеты для мусора',
      'Батарейки',
      'Лампочки',
    ],
  ),
  (id: 'other', title: 'Другое', items: <String>[]),
];

const _enCatalog = [
  (
    id: 'dairy',
    title: 'Dairy',
    items: [
      'Milk',
      'Kefir',
      'Sour cream',
      'Cottage cheese',
      'Butter',
      'Cheese',
      'Yogurt',
      'Eggs'
    ],
  ),
  (
    id: 'bread',
    title: 'Bread and grains',
    items: [
      'Bread',
      'Buckwheat',
      'Rice',
      'Pasta',
      'Oats',
      'Flour',
      'Sugar',
      'Salt'
    ],
  ),
  (
    id: 'produce',
    title: 'Fruit and vegetables',
    items: [
      'Potatoes',
      'Onions',
      'Carrots',
      'Tomatoes',
      'Cucumbers',
      'Cabbage',
      'Garlic',
      'Apples',
      'Bananas',
      'Lemons'
    ],
  ),
  (
    id: 'meat',
    title: 'Meat and fish',
    items: ['Chicken', 'Minced meat', 'Beef', 'Pork', 'Sausage', 'Fish'],
  ),
  (
    id: 'pantry',
    title: 'Pantry and drinks',
    items: [
      'Sunflower oil',
      'Tea',
      'Coffee',
      'Biscuits',
      'Chocolate',
      'Water',
      'Juice',
      'Canned food'
    ],
  ),
  (
    id: 'hygiene',
    title: 'Hygiene and cosmetics',
    items: [
      'Shampoo',
      'Shower gel',
      'Soap',
      'Toothpaste',
      'Toothbrush',
      'Deodorant',
      'Hand cream',
      'Razors',
      'Cotton pads',
      'Pads',
    ],
  ),
  (
    id: 'household',
    title: 'Household',
    items: [
      'Toilet paper',
      'Paper towels',
      'Dish soap',
      'Laundry powder',
      'Sponges',
      'Bin bags',
      'Batteries',
      'Light bulbs',
    ],
  ),
  (id: 'other', title: 'Other', items: <String>[]),
];
