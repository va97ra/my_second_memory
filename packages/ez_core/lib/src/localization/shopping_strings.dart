import 'app_strings.dart';
import 'russian_plural.dart';

/// Строки закупок: вкладка, карточка закупки и её место в календаре.
extension ShoppingStrings on AppStrings {
  String get shopping => isRu ? 'Покупки' : 'Shopping';
  String get shoppingPageHint => isRu
      ? 'Выберите дату закупки без времени или с ним, и в календаре появится зелёная точка. '
          'Чтобы записать расход, укажите цены и нажмите «Подтвердить покупку» '
          'или добавьте чек через «⋯».'
      : 'Choose a date, with or without a time, to mark the shopping trip with '
          'a green dot on the calendar. To record the expense, enter prices and '
          'tap “Confirm purchase” or add a receipt from the “⋯” menu.';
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
  String get shoppingQuantityInvalid =>
      isRu ? 'Укажите число больше нуля' : 'Enter a number above zero';
  String get shoppingTitleHint =>
      isRu ? 'Название, если нужно' : 'Name, if needed';
  String get shoppingAddItems => isRu ? 'Добавить' : 'Add';
  String shoppingPickGoods(int picked) =>
      _counted(isRu ? 'Выбрать товары' : 'Choose items', picked);
  String get shoppingFindGood => isRu ? 'Найти товар' : 'Find an item';
  String get shoppingNewGood => isRu ? 'Новый товар' : 'New item';
  String get shoppingShelfSection => isRu ? 'Отдел' : 'Section';
  String get shoppingNewSection => isRu ? 'Новый отдел' : 'New section';
  String get shoppingSectionTitle => isRu ? 'Название отдела' : 'Section name';
  String get shoppingSectionExample => isRu ? 'Сантехника' : 'Plumbing';
  String get shoppingMore => isRu ? 'Больше' : 'More';
  String get shoppingLess => isRu ? 'Меньше' : 'Less';
  String shoppingInBasket(String quantity) =>
      isRu ? 'в корзине $quantity' : '$quantity in the basket';
  String shoppingPutInBasket(int picked) =>
      _counted(isRu ? 'Положить в корзину' : 'Put in the basket', picked);
  static String _counted(String text, int count) =>
      count == 0 ? text : '$text · $count';
  String shoppingAddNamed(String name) =>
      isRu ? 'Добавить «$name»' : 'Add “$name”';
  String get shoppingUnitPrice => isRu ? 'Цена за единицу' : 'Unit price';
  String get shoppingUnitPriceInvalid =>
      isRu ? 'Укажите цену больше нуля' : 'Enter a price above zero';
  String get shoppingClearReceiptAmount =>
      isRu ? 'Убрать сумму по чеку' : 'Clear receipt amount';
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
  String shoppingProgress(int bought, int total) =>
      isRu ? '$bought из $total' : '$bought of $total';
  String shoppingLeft(int count) => isRu ? 'осталось $count' : '$count left';
  String get shoppingAllBought => isRu ? 'всё куплено' : 'all bought';

  /// Живая строка вкладки: ближайшая закупка и сколько в ней ещё не куплено.
  String shoppingNext(String day, int count) =>
      '$day: ${shoppingToBuy(count, start: false)}';
  String shoppingToBuy(int count, {bool start = true}) => isRu
      ? '${start ? 'Купить' : 'купить'} ещё ${shoppingItemCount(count)}'
      : '${shoppingItemCount(count)} ${start ? 'left to buy' : 'to buy'}';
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
