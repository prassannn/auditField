/// Two ready-made checklists, written as plain JSON (exactly as they will be
/// stored in Postgres). Used by tests, by the server's demo seed and by the
/// app's previews.
library;

import 'models.dart';

Map<String, Object?> _yesNo({bool autoFailOnNo = false}) => {
  'options': [
    {'id': 'yes', 'label': 'Yes', 'tone': 'good', 'score': 1},
    {'id': 'no', 'label': 'No', 'tone': 'bad', 'score': 0, if (autoFailOnNo) 'autoFail': true},
  ],
};

const _passFailNa = {
  'options': [
    {'id': 'pass', 'label': 'Pass', 'tone': 'good', 'score': 1},
    {'id': 'fail', 'label': 'Fail', 'tone': 'bad', 'score': 0},
    {'id': 'na', 'label': 'N/A', 'tone': 'neutral'},
  ],
};

List<Map<String, Object?>> get _defaultBands => [for (final b in defaultGradeBands) b.toJson()];

/// Fire safety walk. Shows: auto-fail, requireOnFail, cascading conditions,
/// section weights, signature and GPS.
final Map<String, Object?> fireSafetyFormJson = {
  'title': 'Fire safety walk',
  'description': 'Monthly check of escape routes and extinguishers.',
  'scoringEnabled': true,
  'gradeBands': _defaultBands,
  'sections': [
    {
      'id': 'escape',
      'title': 'Escape routes',
      'fields': [
        {
          'id': 'exits_clear',
          'type': 'yes_no',
          'label': 'Are all fire exits clear of obstructions?',
          'required': true,
          'allowPhoto': true,
          'allowComment': true,
          'allowAction': true,
          'requireOnFail': {'photo': true, 'action': true},
          'defaultActionText': 'Clear the blocked fire exit.',
          ..._yesNo(autoFailOnNo: true),
        },
        {
          'id': 'blocked_exit',
          'type': 'short_text',
          'label': 'Which exit was blocked?',
          'required': true,
          'condition': {
            'logic': 'all',
            'rules': [
              {'fieldId': 'exits_clear', 'operator': 'equals', 'value': 'No'},
            ],
          },
        },
        {
          'id': 'emergency_lights',
          'type': 'pass_fail_na',
          'label': 'Emergency lighting working?',
          'required': true,
          ..._passFailNa,
        },
      ],
    },
    {
      'id': 'extinguishers',
      'title': 'Extinguishers',
      'weight': 2,
      'fields': [
        {
          'id': 'extinguisher_count',
          'type': 'number',
          'label': 'How many extinguishers are on this floor?',
          'required': true,
          'min': 0,
        },
        {
          'id': 'extinguishers_serviced',
          'type': 'pass_fail_na',
          'label': 'All serviced within the last 12 months?',
          'required': true,
          'condition': {
            'logic': 'all',
            'rules': [
              {'fieldId': 'extinguisher_count', 'operator': 'gt', 'value': '0'},
            ],
          },
          ..._passFailNa,
        },
        {
          'id': 'last_service',
          'type': 'date',
          'label': 'Date of the last service',
          'condition': {
            'logic': 'all',
            'rules': [
              {'fieldId': 'extinguishers_serviced', 'operator': 'is_passed'},
            ],
          },
        },
      ],
    },
    {
      'id': 'signoff',
      'title': 'Sign-off',
      'fields': [
        {
          'id': 'signoff_note',
          'type': 'instruction',
          'label': 'Walk the whole floor before signing.',
        },
        {'id': 'gps', 'type': 'location', 'label': 'Where was this audit done?'},
        {'id': 'signature', 'type': 'signature', 'label': 'Inspector signature', 'required': true},
      ],
    },
  ],
};

/// Kitchen hygiene. Shows: temperatures with ranges (one auto-fails),
/// multi-select, rating, and a whole SECTION with a condition.
final Map<String, Object?> kitchenHygieneFormJson = {
  'title': 'Kitchen hygiene',
  'description': 'Daily food safety check.',
  'scoringEnabled': true,
  'gradeBands': _defaultBands,
  'sections': [
    {
      'id': 'cold',
      'title': 'Cold storage',
      'fields': [
        {
          'id': 'chiller',
          'type': 'temperature',
          'label': 'Walk-in chiller',
          'unit': 'C',
          'min': 0,
          'max': 5,
          'autoFail': true,
          'required': true,
          'allowPhoto': true,
          'requireOnFail': {'photo': true},
        },
        {
          'id': 'freezer',
          'type': 'temperature',
          'label': 'Freezer',
          'unit': 'C',
          'min': -25,
          'max': -18,
        },
      ],
    },
    {
      'id': 'clean',
      'title': 'Cleanliness',
      'weight': 2,
      'fields': [
        {
          'id': 'surfaces',
          'type': 'compliance',
          'label': 'Food-contact surfaces sanitised',
          'required': true,
          'options': [
            {'id': 'c', 'label': 'Compliant', 'tone': 'good', 'score': 1},
            {'id': 'nc', 'label': 'Non-compliant', 'tone': 'bad', 'score': 0},
            {'id': 'na', 'label': 'N/A', 'tone': 'neutral'},
          ],
        },
        {
          'id': 'pests',
          'type': 'multi_select',
          'label': 'Signs of pests',
          'options': [
            {'id': 'none', 'label': 'None seen', 'tone': 'good'},
            {'id': 'droppings', 'label': 'Droppings', 'tone': 'bad'},
            {'id': 'gnaw', 'label': 'Gnaw marks', 'tone': 'bad'},
          ],
        },
        {
          'id': 'pest_notes',
          'type': 'paragraph',
          'label': 'Describe what you found',
          'required': true,
          'condition': {
            'logic': 'all',
            'rules': [
              {'fieldId': 'pests', 'operator': 'is_failed'},
            ],
          },
        },
        {'id': 'cleanliness', 'type': 'rating', 'label': 'Overall cleanliness (1–5)', 'max': 5},
      ],
    },
    {
      'id': 'deep_clean',
      'title': 'Deep-clean follow-up',
      'condition': {
        'logic': 'any',
        'rules': [
          {'fieldId': 'surfaces', 'operator': 'is_failed'},
          {'fieldId': 'pests', 'operator': 'is_failed'},
        ],
      },
      'fields': [
        {
          'id': 'deep_clean_booked',
          'type': 'dropdown',
          'label': 'Deep clean booked?',
          'required': true,
          'options': [
            {'id': 'yes', 'label': 'Yes', 'tone': 'good', 'score': 1},
            {'id': 'not_yet', 'label': 'Not yet', 'tone': 'bad', 'score': 0},
          ],
        },
        {'id': 'cleaning_log', 'type': 'barcode', 'label': 'Scan the cleaning log QR code'},
      ],
    },
  ],
};

final sampleForms = [
  FormDefinition.fromJson(fireSafetyFormJson),
  FormDefinition.fromJson(kitchenHygieneFormJson),
];
