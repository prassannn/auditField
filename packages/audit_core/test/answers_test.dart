import 'package:audit_core/audit_core.dart';
import 'package:test/test.dart';

void main() {
  test('isAnswered', () {
    expect(isAnswered(null), isFalse);
    expect(isAnswered(''), isFalse);
    expect(isAnswered('   '), isFalse);
    expect(isAnswered([]), isFalse);
    expect(isAnswered(<String, Object?>{}), isFalse);
    expect(isAnswered('x'), isTrue);
    expect(isAnswered(0), isTrue, reason: 'zero is a real reading');
    expect(isAnswered(false), isTrue, reason: 'an unticked box is an answer');
    expect(isAnswered(['a']), isTrue);
  });

  test('jsString prints whole doubles like JavaScript', () {
    expect(jsString(5.0), '5');
    expect(jsString(4.5), '4.5');
    expect(jsString(-3.0), '-3');
    expect(jsString(true), 'true');
  });

  test('looseEquals compares text forms, ignoring case and spaces', () {
    expect(looseEquals('Yes', ' yes '), isTrue);
    expect(looseEquals(5, '5'), isTrue);
    expect(looseEquals(5.0, '5'), isTrue);
    expect(looseEquals(true, 'Yes'), isTrue);
    expect(looseEquals(false, 'no'), isTrue);
    expect(looseEquals(true, 'no'), isFalse);
    expect(looseEquals(['A', 'B'], 'b'), isTrue);
    expect(looseEquals(null, ''), isFalse);
  });

  test('toNumber accepts numbers and numeric text only', () {
    expect(toNumber(7), 7.0);
    expect(toNumber(' 12.5 '), 12.5);
    expect(toNumber('-18'), -18.0);
    expect(toNumber(''), isNull);
    expect(toNumber('abc'), isNull);
    expect(toNumber('Infinity'), isNull);
    expect(toNumber(double.nan), isNull);
    expect(toNumber(true), isNull);
  });

  test('round2 matches JavaScript Math.round', () {
    expect(round2(100 / 3), 33.33);
    expect(round2(2.675), 2.68);
    expect(round2(1.005), 1.0, reason: '1.005 × 100 is really 100.4999… in binary');
    expect(round2(-0.125), -0.12, reason: 'JS rounds halves up; Dart round() would give -0.13');
  });
}
