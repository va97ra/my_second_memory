import 'app_strings.dart';
import 'russian_plural.dart';

/// Строки закупок: вкладка, карточка закупки и её место в календаре.
extension ShoppingStrings on AppStrings {
  String get shopping => isRu ? 'Покупки' : 'Shopping';
  String get shoppingPageHint => isRu
      ? 'Закупки живут только здесь. У закупки есть день и примерное время: '
          'с ними она видна в календаре. Цену вписывают, когда купили, а '
          '«Подтвердить покупку» записывает сумму в расходы.'
      : 'Shopping trips live only here. A trip with a day and an approximate '
          'time shows in the calendar. Fill in prices once bought; '
          '“Confirm purchase” records the total as an expense.';
  String get addShopping => isRu ? 'Новая закупка' : 'New shopping trip';
  String get shoppingEmpty =>
      isRu ? 'Закупок пока нет' : 'No shopping trips yet';
  String get shoppingItemName => isRu ? 'Что купить' : 'What to buy';
  String get shoppingQuantity => isRu ? 'Сколько' : 'How many';
  String get shoppingTitleHint =>
      isRu ? 'Название, если нужно' : 'Name, if needed';
  String get shoppingAddHint => isRu ? 'Добавить…' : 'Add…';
  String shoppingAddNamed(String name) =>
      isRu ? 'Добавить «$name»' : 'Add “$name”';
  String get shoppingPrice => isRu ? 'цена' : 'price';
  String get shoppingNoDate => isRu ? 'Без даты' : 'No date';
  String get shoppingTomorrow => isRu ? 'Завтра' : 'Tomorrow';
  String get shoppingPickDate => isRu ? 'Выбрать дату…' : 'Pick a date…';
  String get shoppingNoTime => isRu ? 'Без времени' : 'No time';
  String get shoppingPickTime => isRu ? 'Выбрать время…' : 'Pick a time…';
  String get shoppingAhead => isRu ? 'Впереди' : 'Ahead';
  String get shoppingConfirmedSection => isRu ? 'Подтверждённые' : 'Confirmed';
  String get shoppingFrequent => isRu ? 'Часто берёшь' : 'You often buy';
  String get shoppingTotal => isRu ? 'Итого' : 'Total';
  String shoppingBoughtOf(int bought, int total) =>
      isRu ? 'куплено $bought из $total' : '$bought of $total bought';
  String shoppingItemCount(int count) => isRu
      ? '$count ${russianPlural(count, 'позиция', 'позиции', 'позиций')}'
      : '$count ${count == 1 ? 'item' : 'items'}';
  String get shoppingConfirm =>
      isRu ? 'Подтвердить покупку' : 'Confirm purchase';
  String get shoppingConfirmedNote => isRu
      ? 'Подтверждено · сумма в расходах'
      : 'Confirmed · total is in expenses';
  String get shoppingReopen => isRu ? 'Вернуть в работу' : 'Reopen';
  String get shoppingRemoveItem => isRu ? 'Убрать из списка' : 'Remove';
  String get deleteShoppingQuestion =>
      isRu ? 'Удалить закупку?' : 'Delete this shopping trip?';
  String get deleteConfirmedShoppingNote => isRu
      ? 'Её расход в финансах удалится вместе с ней.'
      : 'Its expense in finance is deleted with it.';

  /// Стартовый набор каталога: чтобы в первый день было из чего выбирать.
  /// Всё, что человек купит сам, добавляется к нему из закупок.
  List<({String title, List<String> items})> get shoppingStarterCatalog =>
      isRu ? _ruCatalog : _enCatalog;
}

const _ruCatalog = [
  (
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
    title: 'Бытовое',
    items: [
      'Туалетная бумага',
      'Бумажные полотенца',
      'Средство для посуды',
      'Порошок',
      'Мыло',
      'Шампунь',
      'Зубная паста',
      'Губки',
      'Пакеты для мусора',
      'Батарейки',
    ],
  ),
];

const _enCatalog = [
  (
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
    title: 'Meat and fish',
    items: ['Chicken', 'Minced meat', 'Beef', 'Pork', 'Sausage', 'Fish'],
  ),
  (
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
    title: 'Household',
    items: [
      'Toilet paper',
      'Paper towels',
      'Dish soap',
      'Laundry powder',
      'Soap',
      'Shampoo',
      'Toothpaste',
      'Sponges',
      'Bin bags',
      'Batteries'
    ],
  ),
];
