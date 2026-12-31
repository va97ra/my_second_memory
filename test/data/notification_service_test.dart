import 'package:flutter_test/flutter_test.dart';
import 'package:ez_data/ez_data.dart';

void main() {
  test('reminder payload is decoded safely', () {
    expect(
      decodeReminderPayload(
        '{"source":"memory_reminder","itemId":"record-1"}',
      ),
      containsPair('itemId', 'record-1'),
    );
    expect(decodeReminderPayload('not-json'), isNull);
    expect(decodeReminderPayload(null), isNull);
  });

  test('массив не является записью уведомления', () {
    expect(decodeReminderPayload('[]'), isNull);
  });
}
