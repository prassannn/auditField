import 'package:audit_core/audit_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  test('default bands; at a shared edge the earlier (better) band wins', () {
    String? g(double? p) => gradeFor(fire, p)?.label;
    expect(g(100), 'Excellent');
    expect(g(90), 'Excellent');
    expect(g(89.99), 'Good');
    expect(g(75), 'Good');
    expect(g(50), 'Needs improvement');
    expect(g(49.99), 'Fail');
    expect(g(0), 'Fail');
    expect(g(null), isNull);
  });

  test('no bands means no grade', () {
    expect(gradeFor(FormDefinition.fromJson({'title': 'T'}), 80), isNull);
  });

  test('auto-fail forces the worst band, even at 100 %', () {
    expect(resolveGrade(fire, 100, autoFailed: true)?.id, 'fail');
    expect(resolveGrade(fire, 100)?.id, 'excellent');
  });

  group('validateGradeBands', () {
    GradeBand band(String id, double min, double max) =>
        GradeBand(id: id, label: id, min: min, max: max, color: '#000');

    test('the defaults are clean', () {
      expect(validateGradeBands(defaultGradeBands).isEmpty, isTrue);
    });

    test('finds gaps, overlaps and upside-down bands', () {
      expect(validateGradeBands([band('a', 0, 50), band('b', 60, 100)]).gaps, [(50.0, 60.0)]);
      expect(validateGradeBands([band('a', 0, 60), band('b', 50, 100)]).overlaps, [('a', 'b')]);
      expect(validateGradeBands([band('x', 80, 20)]).inverted, ['x']);
      expect(validateGradeBands([]).gaps, [(0.0, 100.0)]);
    });
  });
}
