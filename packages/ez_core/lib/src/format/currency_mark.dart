/// Знак валюты для суммы на экране: «461 ₽», а не «461 RUB».
///
/// У привычных валют — их знак, у остальных — код: знак редкой валюты
/// узнают хуже, чем её код.
String currencyMark(String currencyCode) => switch (currencyCode) {
      'RUB' => '₽',
      'USD' => r'$',
      'EUR' => '€',
      'GBP' => '£',
      'CNY' || 'JPY' => '¥',
      'KZT' => '₸',
      'UAH' => '₴',
      'TRY' => '₺',
      _ => currencyCode,
    };

/// Сумма со знаком валюты: «461 ₽».
String formatMoneyWithMark(String amount, String currencyCode) =>
    '$amount ${currencyMark(currencyCode)}';
