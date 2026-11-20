/// Денежная сумма, набранная человеком: положительное десятичное число
/// строкой, без хвостовых нулей. В `double` деньги не живут — копейки
/// терялись бы при сложении.
///
/// Запятая и точка равноправны. Ноль и отрицательные числа — не сумма.
String normalizedMoneyAmount(String value) {
  final normalized = value.trim().replaceAll(',', '.');
  final match = RegExp(r'^(?:0|[1-9]\d*)(?:\.\d+)?$').firstMatch(normalized);
  if (match == null || RegExp(r'^0(?:\.0+)?$').hasMatch(normalized)) {
    throw const FormatException('Money amount must be positive');
  }
  var result = normalized;
  if (result.contains('.')) {
    result = result.replaceFirst(RegExp(r'0+$'), '');
    result = result.replaceFirst(RegExp(r'\.$'), '');
  }
  return result;
}

/// То же, но для поля, которое можно оставить пустым: пустое и неверное
/// дают `null`.
String? tryNormalizedMoneyAmount(String value) {
  if (value.trim().isEmpty) return null;
  try {
    return normalizedMoneyAmount(value);
  } on FormatException {
    return null;
  }
}
