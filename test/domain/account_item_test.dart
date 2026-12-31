import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String? siteOf(String website) => AccountItem(
        id: 'a',
        serviceName: 'Сервис',
        login: '',
        password: '',
        website: website,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ).siteName;

  test('от адреса остаётся только сайт', () {
    expect(siteOf('https://www.mail.test/inbox?user=me'), 'mail.test');
    expect(siteOf(' mail.test '), 'mail.test');
    expect(siteOf('https://почта.рф/вход'), 'почта.рф');
    // Почта, вписанная в поле сайта, логина не выдаёт.
    expect(siteOf('user@mail.test'), 'mail.test');
  });

  test('не адрес на карточку не попадает', () {
    for (final text in ['', 'пароль 123', 'secret', 'https://']) {
      expect(siteOf(text), isNull, reason: text);
    }
  });
}
