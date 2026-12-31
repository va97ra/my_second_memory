import 'package:ez_design/src/components/readout/segment_digit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('число раскладывается по разрядам, точка не занимает своего', () {
    final digits = SegmentDigit.read('−12.5')!;
    expect(digits, hasLength(4));
    expect(digits[0].segments, 'g');
    expect(digits[2].dot, isTrue);
    expect(digits.where((digit) => digit.dot), hasLength(1));
  });

  test('порядок числа тоже пишется сегментами', () {
    expect(SegmentDigit.read('1.5e+20'), hasLength(5));
    expect(SegmentDigit.read(''), isEmpty);
  });

  test('буквы сегментами не пишутся', () {
    expect(SegmentDigit.read('Деление на ноль'), isNull);
    expect(SegmentDigit.read('3/4'), isNull);
  });
}
