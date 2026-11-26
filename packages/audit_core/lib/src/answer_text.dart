/// An answer as readable text, e.g. for the PDF report.
library;

import 'answers.dart';
import 'models.dart';

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String formatAnswer(AuditField field, Object? value) {
  if (!isAnswered(value)) return '—';
  switch (field.type) {
    case FieldType.temperature:
      return '${jsString(value)} °${field.unit == TemperatureUnit.f ? 'F' : 'C'}';
    case FieldType.date:
      final d = DateTime.tryParse('$value');
      return d == null ? '$value' : '${d.day} ${_months[d.month - 1]} ${d.year}';
    case FieldType.rating:
      return '${jsString(value)} of ${jsString(field.max ?? 5)}';
    case FieldType.photo:
      final n = value is List ? value.length : 1;
      return '$n photo${n == 1 ? '' : 's'}';
    case FieldType.signature:
      return 'Signed';
    case FieldType.location:
      return value is Map ? '${value['lat']}, ${value['lng']} (±${value['accuracy']} m)' : '$value';
    default:
      return value is List ? value.map(jsString).join(', ') : jsString(value);
  }
}
