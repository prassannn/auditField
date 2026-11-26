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

/// 25 Nov 2026
String formatDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

/// 25 Nov 2026, 14:05
String formatDateTime(DateTime d) {
  final local = d.toLocal();
  return '${formatDate(local)}, ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}

/// 2026-11-25 (how dates are stored in answers)
String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// 87.5 → "87.5 %", 100.0 → "100 %"
String formatPercent(double p) => '${p == p.roundToDouble() ? p.round() : p.toStringAsFixed(1)} %';
