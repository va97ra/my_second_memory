/// Длиннее числа на табло не набирают.
const int _maxLength = 14;

/// Что станет на табло с числом [raw] после клавиши [key]. [fresh] — число
/// ещё не трогали, и цифра начинает новое.
String converterTyped(String raw, String key, {required bool fresh}) {
  final typed = fresh ? '' : raw;
  final afterDigit = typed.isNotEmpty && _digit.hasMatch(typed);
  switch (key) {
    case 'C':
      return '0';
    case 'backspace':
      final left = raw.substring(0, raw.isEmpty ? 0 : raw.length - 1).trim();
      return left.isEmpty || left == '-' ? '0' : left;
    case '±':
      return raw.startsWith('-') ? raw.substring(1) : '-$raw';
    case '.':
      if (typed.isEmpty) return '0.';
      return afterDigit && !typed.contains(RegExp('[./]')) ? '$typed.' : raw;
    case '/':
    case ' ':
      // «1 1/2»: пробел отделяет целое, черта — знаменатель.
      return afterDigit &&
              !typed.contains(RegExp('[./]')) &&
              !(key == ' ' && typed.contains(' '))
          ? '$typed$key'
          : raw;
  }
  if (typed.length >= _maxLength) return raw;
  if (typed.isEmpty || typed == '0') return key == '00' ? '0' : key;
  return typed == '-0' ? '-$key' : '$typed$key';
}

final _digit = RegExp(r'\d$');
