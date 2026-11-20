import 'app_strings.dart';

/// Названия валют словами: три буквы кода узнают не все.
extension CurrencyNames on AppStrings {
  /// Название валюты [code]; у незнакомой — сам код.
  String currencyName(String code) => (isRu ? _ru[code] : _en[code]) ?? code;

  /// Подпись в списке валют: «USD — Доллар США».
  String currencyLabel(String code) {
    final name = currencyName(code);
    return name == code ? code : '$code — $name';
  }
}

const _ru = {
  'RUB': 'Российский рубль',
  'USD': 'Доллар США',
  'EUR': 'Евро',
  'GBP': 'Фунт стерлингов',
  'CNY': 'Китайский юань',
  'JPY': 'Японская иена',
  'KZT': 'Казахстанский тенге',
  'BYN': 'Белорусский рубль',
  'AMD': 'Армянский драм',
  'GEL': 'Грузинский лари',
  'UZS': 'Узбекский сум',
  'KGS': 'Киргизский сом',
  'TJS': 'Таджикский сомони',
  'TRY': 'Турецкая лира',
  'AED': 'Дирхам ОАЭ',
  'INR': 'Индийская рупия',
  'CHF': 'Швейцарский франк',
  'CAD': 'Канадский доллар',
  'AUD': 'Австралийский доллар',
  'NZD': 'Новозеландский доллар',
  'PLN': 'Польский злотый',
  'CZK': 'Чешская крона',
  'SEK': 'Шведская крона',
  'NOK': 'Норвежская крона',
  'DKK': 'Датская крона',
  'BRL': 'Бразильский реал',
  'MXN': 'Мексиканское песо',
  'KRW': 'Южнокорейская вона',
  'THB': 'Тайский бат',
  'VND': 'Вьетнамский донг',
};

const _en = {
  'RUB': 'Russian ruble',
  'USD': 'US dollar',
  'EUR': 'Euro',
  'GBP': 'Pound sterling',
  'CNY': 'Chinese yuan',
  'JPY': 'Japanese yen',
  'KZT': 'Kazakhstani tenge',
  'BYN': 'Belarusian ruble',
  'AMD': 'Armenian dram',
  'GEL': 'Georgian lari',
  'UZS': 'Uzbekistani som',
  'KGS': 'Kyrgyzstani som',
  'TJS': 'Tajikistani somoni',
  'TRY': 'Turkish lira',
  'AED': 'UAE dirham',
  'INR': 'Indian rupee',
  'CHF': 'Swiss franc',
  'CAD': 'Canadian dollar',
  'AUD': 'Australian dollar',
  'NZD': 'New Zealand dollar',
  'PLN': 'Polish zloty',
  'CZK': 'Czech koruna',
  'SEK': 'Swedish krona',
  'NOK': 'Norwegian krone',
  'DKK': 'Danish krone',
  'BRL': 'Brazilian real',
  'MXN': 'Mexican peso',
  'KRW': 'South Korean won',
  'THB': 'Thai baht',
  'VND': 'Vietnamese dong',
};
