import 'dart:typed_data';

import 'package:audit_core/audit_core.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/database/app_database.dart';
import '../../core/formatters.dart';
import '../actions/action_repository.dart';
import '../audits/data/audit_repository.dart';

/// Builds the audit report as a PDF, entirely on the phone (works offline).
/// [loadImage] returns a photo's bytes (or null if it isn't available).
Future<Uint8List> buildAuditPdf({
  required LocalAudit audit,
  required List<ActionRow> actions,
  required Future<Uint8List?> Function(String attachmentId) loadImage,
  pw.ThemeData? theme,
}) async {
  final row = audit.row;
  final definition = audit.definition;
  final answers = audit.answers;
  final result = evaluateAudit(definition, answers);
  final visibility = resolveVisibility(definition, answers);

  // Load every image first (pdf widgets are built synchronously).
  final images = <String, pw.MemoryImage>{};
  Future<void> load(String id) async {
    final bytes = await loadImage(id);
    if (bytes != null && bytes.isNotEmpty) images[id] = pw.MemoryImage(bytes);
  }

  for (final ref in definition.inputFields) {
    final value = answers[ref.field.id];
    if (ref.field.type == FieldType.photo && value is List) {
      for (final id in value) {
        await load('$id');
      }
    }
    if (ref.field.type == FieldType.signature && value is String) await load(value);
    for (final id in audit.evidence[ref.field.id]?.photoAttachmentIds ?? const <String>[]) {
      await load(id);
    }
  }

  final doc = pw.Document(
    title: row.formTitle,
    author: row.createdByName,
    creator: 'FieldAudit',
    theme: theme,
  );
  final muted = PdfColors.grey700;
  pw.Widget kv(String k, String v) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 2),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 90,
          child: pw.Text(k, style: pw.TextStyle(color: muted)),
        ),
        pw.Expanded(child: pw.Text(v)),
      ],
    ),
  );

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      footer: (context) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          'Page ${context.pageNumber} of ${context.pagesCount}',
          style: pw.TextStyle(color: muted, fontSize: 9),
        ),
      ),
      build: (context) => [
        pw.Text(row.formTitle, style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 8),
        kv('Site', row.siteName ?? 'No site'),
        kv('Inspector', row.createdByName),
        kv('Started', formatDateTime(row.startedAt)),
        if (row.submittedAt != null) kv('Submitted', formatDateTime(row.submittedAt!)),
        if (result.scorePercent != null) kv('Score', formatPercent(result.scorePercent!)),
        if (result.grade != null) kv('Grade', result.grade!.label),
        if (result.autoFailed)
          pw.Container(
            margin: const pw.EdgeInsets.only(top: 8),
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.red700)),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'AUTO-FAILED',
                  style: pw.TextStyle(color: PdfColors.red700, fontWeight: pw.FontWeight.bold),
                ),
                for (final f in result.autoFailures) pw.Text('${f.label}: ${f.answerLabel}'),
              ],
            ),
          ),
        for (final section in definition.sections)
          if (!visibility.hiddenSectionIds.contains(section.id) &&
              section.fields.any((f) => visibility.visibleFieldIds.contains(f.id))) ...[
            pw.SizedBox(height: 16),
            pw.Text(
              section.title,
              style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold),
            ),
            pw.Divider(color: PdfColors.grey400),
            for (final field in section.fields)
              if (visibility.visibleFieldIds.contains(field.id))
                _question(field, answers[field.id], audit.evidence[field.id], images, muted),
          ],
        if (actions.isNotEmpty) ...[
          pw.SizedBox(height: 16),
          pw.Text(
            'Corrective actions',
            style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold),
          ),
          pw.Divider(color: PdfColors.grey400),
          for (final a in actions)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 6),
              child: pw.Text(
                '• ${a.title} — ${a.priority}, ${ActionStatus.label(a.status)}'
                '${a.ownerName == null ? '' : ', owner ${a.ownerName}'}'
                '${a.dueDate == null ? '' : ', due ${formatDate(DateTime.parse(a.dueDate!))}'}',
              ),
            ),
        ],
      ],
    ),
  );
  return doc.save();
}

pw.Widget _question(
  AuditField field,
  Object? value,
  FieldEvidence? evidence,
  Map<String, pw.MemoryImage> images,
  PdfColor muted,
) {
  final outcome = answerOutcome(field, value);
  final photoIds = [
    if (field.type == FieldType.photo && value is List) ...value.map((v) => '$v'),
    ...?evidence?.photoAttachmentIds,
  ];
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 10),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(child: pw.Text(field.label)),
            pw.SizedBox(width: 12),
            pw.Text(
              formatAnswer(field, value),
              style: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: outcome == Outcome.fail ? PdfColors.red700 : null,
              ),
            ),
          ],
        ),
        if ((evidence?.comment ?? '').isNotEmpty)
          pw.Text('Comment: ${evidence!.comment}', style: pw.TextStyle(color: muted, fontSize: 10)),
        if (field.type == FieldType.signature && images[value] != null)
          pw.Container(
            height: 60,
            margin: const pw.EdgeInsets.only(top: 4),
            child: pw.Image(images[value]!),
          ),
        if (photoIds.any(images.containsKey))
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 4),
            child: pw.Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final id in photoIds)
                  if (images[id] != null)
                    pw.Image(images[id]!, width: 110, height: 82, fit: pw.BoxFit.cover),
              ],
            ),
          ),
      ],
    ),
  );
}

/// The report font (Roboto, bundled with the app). Loaded once.
Future<pw.ThemeData>? _theme;

Future<pw.ThemeData> pdfTheme(Future<ByteData> Function(String asset) load) => _theme ??= () async {
  final regular = pw.Font.ttf(await load('assets/fonts/Roboto-Regular.ttf'));
  final bold = pw.Font.ttf(await load('assets/fonts/Roboto-Bold.ttf'));
  return pw.ThemeData.withFont(base: regular, bold: bold);
}();
