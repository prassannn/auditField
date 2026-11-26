import 'package:audit_core/audit_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  Map<String, String> errorsOf(List<FieldError> errors) => {
    for (final e in errors) e.fieldId: e.message,
  };

  test('required visible questions must be answered; hidden ones never', () {
    expect(errorsOf(validateAnswers(fire, {})), {
      'exits_clear': 'This question is required.',
      'emergency_lights': 'This question is required.',
      'extinguisher_count': 'This question is required.',
      'signature': 'This question is required.',
    });
  });

  test('numbers and their limits', () {
    String? err(Object? v) =>
        errorsOf(validateAnswers(fire, {'extinguisher_count': v}))['extinguisher_count'];
    expect(err('lots'), 'Enter a number.');
    expect(err(-1), 'Must be 0 or more.');
    expect(err(4), isNull);
    final rating = errorsOf(validateAnswers(kitchen, {'cleanliness': 6}))['cleanliness'];
    expect(rating, 'Must be 5 or less.');
  });

  test('choices must be one of the listed options', () {
    expect(
      errorsOf(validateAnswers(fire, {'emergency_lights': 'Maybe'}))['emergency_lights'],
      'Select one of the listed options.',
    );
    expect(
      errorsOf(
        validateAnswers(kitchen, {
          'pests': ['Rats'],
        }),
      )['pests'],
      'Select only the listed options.',
    );
  });

  test('email and URL formats', () {
    final def = form([
      {'id': 'e', 'type': 'email', 'label': 'E'},
      {'id': 'u', 'type': 'url', 'label': 'U'},
    ]);
    expect(errorsOf(validateAnswers(def, {'e': 'not-an-email', 'u': 'example.com'})), {
      'e': 'Enter a valid email address.',
      'u': 'Enter a valid URL (including https://).',
    });
    expect(validateAnswers(def, {'e': 'a@b.co', 'u': 'https://example.com'}), isEmpty);
  });

  group('requireOnFail', () {
    const failed = {
      'exits_clear': 'No',
      'blocked_exit': 'East stairs',
      'emergency_lights': 'Pass',
      'extinguisher_count': 0,
      'signature': 'sig-1',
    };

    test('a failed answer needs its photo and action', () {
      expect(errorsOf(validateAnswers(fire, failed)), {
        'exits_clear':
            'This answer failed — add a photo and a corrective action before submitting.',
      });
    });

    test('evidence satisfies it', () {
      final ok = validateAnswers(
        fire,
        failed,
        evidence: {
          'exits_clear': const FieldEvidence(photoAttachmentIds: ['p1'], action: 'Move the boxes'),
        },
      );
      expect(ok, isEmpty);
    });

    test('an action RECORD counts as the action', () {
      final errors = validateAnswers(
        fire,
        failed,
        evidence: {
          'exits_clear': const FieldEvidence(photoAttachmentIds: ['p1']),
        },
        actionFieldIds: {'exits_clear'},
      );
      expect(errors, isEmpty);
    });

    test('a made-up photo id does not count when real ids are known', () {
      final errors = validateAnswers(
        fire,
        failed,
        evidence: {
          'exits_clear': const FieldEvidence(photoAttachmentIds: ['forged'], action: 'x'),
        },
        realPhotoIds: {
          'exits_clear': {'p1'},
        },
      );
      expect(errorsOf(errors)['exits_clear'], contains('a photo'));
    });

    test('a passing answer needs nothing extra', () {
      final passing = {...failed, 'exits_clear': 'Yes'}..remove('blocked_exit');
      expect(validateAnswers(fire, passing), isEmpty);
    });
  });

  test('failEvidenceMessage joins with commas and "and"', () {
    expect(failEvidenceMessage(['a photo']), 'This answer failed — add a photo before submitting.');
    expect(
      failEvidenceMessage(['a photo', 'a comment', 'a corrective action']),
      'This answer failed — add a photo, a comment and a corrective action before submitting.',
    );
  });
}
