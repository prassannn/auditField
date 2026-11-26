import 'dart:convert';

import 'package:audit_core/audit_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  test('a clean fire audit is Excellent', () {
    final r = evaluateAudit(fire, {
      'exits_clear': 'Yes',
      'emergency_lights': 'Pass',
      'extinguisher_count': 3,
      'extinguishers_serviced': 'Pass',
    });
    expect(r.scorePercent, 100);
    expect(r.autoFailed, isFalse);
    expect(r.grade?.label, 'Excellent');
  });

  test('a blocked exit forces Fail, even though the score says 50 %', () {
    final r = evaluateAudit(fire, {
      'exits_clear': 'No',
      'emergency_lights': 'Pass',
      'extinguisher_count': 0,
    });
    expect(r.scorePercent, 50);
    expect(gradeFor(fire, 50)?.label, 'Needs improvement', reason: 'what the score alone gives');
    expect(r.autoFailed, isTrue);
    expect(r.grade?.label, 'Fail');
  });

  test('server and app agree: same result after the form travels as JSON', () {
    const answers = {
      'chiller': 8,
      'freezer': -20,
      'surfaces': 'Non-compliant',
      'deep_clean_booked': 'Yes',
    };
    final viaJson = FormDefinition.fromJson(
      jsonDecode(jsonEncode(kitchen.toJson())) as Map<String, Object?>,
    );
    final a = evaluateAudit(kitchen, answers);
    final b = evaluateAudit(viaJson, answers);
    expect(b.scorePercent, a.scorePercent);
    expect(b.grade?.id, a.grade?.id);
    expect(a.autoFailures.single.fieldId, 'chiller');
  });
}
