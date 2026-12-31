import 'package:ez_core/ez_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 30, 12);
  final ru = AppStrings(const Locale('ru'));
  final en = AppStrings(const Locale('en'));

  test('давность названа одной крупной мерой', () {
    String ago(Duration gone) => ru.timeAgo(now.subtract(gone), now);
    expect(ago(const Duration(seconds: 20)), 'только что');
    expect(ago(const Duration(minutes: 1)), 'минуту назад');
    expect(ago(const Duration(minutes: 5)), '5 минут назад');
    expect(ago(const Duration(hours: 1, minutes: 30)), 'час назад');
    expect(ago(const Duration(hours: 22)), '22 часа назад');
    expect(ago(const Duration(days: 1)), 'день назад');
    expect(ago(const Duration(days: 13)), '13 дней назад');
    expect(ago(const Duration(days: 21)), '3 недели назад');
    expect(ago(const Duration(days: 61)), '2 месяца назад');
  });

  test('часы перевели назад — момент не оказывается в будущем', () {
    expect(ru.timeAgo(now.add(const Duration(hours: 3)), now), 'только что');
  });

  test('английская подпись склоняется', () {
    expect(
        en.timeAgo(now.subtract(const Duration(hours: 1)), now), '1 hour ago');
    expect(
        en.timeAgo(now.subtract(const Duration(days: 3)), now), '3 days ago');
  });
}
