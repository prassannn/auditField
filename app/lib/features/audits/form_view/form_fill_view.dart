import 'package:audit_core/audit_core.dart';
import 'package:material_ui/material_ui.dart';

import 'field_input.dart';

/// Draws a whole checklist and re-checks visibility on every answer.
///
/// It is STATELESS: the answers live with whoever uses it (a preview keeps
/// them in memory; the audit screen saves them to the database). Extra parts
/// (photos, comments, actions, media inputs) are plugged in by the caller.
class FormFillView extends StatelessWidget {
  const FormFillView({
    super.key,
    required this.definition,
    required this.answers,
    required this.onAnswer,
    this.errors = const {},
    this.readOnly = false,
    this.header,
    this.mediaInputBuilder,
    this.extrasBuilder,
    this.fieldKeys,
  });

  final FormDefinition definition;
  final Answers answers;
  final void Function(String fieldId, Object? value) onAnswer;

  /// Validation messages by field id (shown under the question).
  final Map<String, String> errors;
  final bool readOnly;
  final Widget? header;

  /// Draws photo / signature / location / barcode questions.
  final Widget Function(AuditField field)? mediaInputBuilder;

  /// Optional row under a question: photos, comment, corrective action.
  final Widget? Function(AuditField field)? extrasBuilder;

  /// Lets the caller scroll to a question (e.g. the first error).
  final Map<String, GlobalKey>? fieldKeys;

  static const _media = {
    FieldType.photo,
    FieldType.signature,
    FieldType.location,
    FieldType.barcode,
  };

  @override
  Widget build(BuildContext context) {
    final visibility = resolveVisibility(definition, answers);
    final items = <Widget>[?header];
    for (final section in definition.sections) {
      if (visibility.hiddenSectionIds.contains(section.id)) continue;
      final fields = [
        for (final f in section.fields)
          if (!f.type.isInput || visibility.visibleFieldIds.contains(f.id)) f,
      ];
      if (!fields.any((f) => f.type.isInput)) continue;
      items.add(_SectionTitle(section));
      for (final field in fields) {
        items.add(_buildField(context, field));
      }
    }
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 120), children: items);
  }

  Widget _buildField(BuildContext context, AuditField field) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    switch (field.type) {
      case FieldType.instruction:
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          color: scheme.secondaryContainer,
          child: ListTile(leading: const Icon(Icons.info_outline), title: Text(field.label)),
        );
      case FieldType.sectionHeader:
        return Padding(
          padding: const EdgeInsets.fromLTRB(0, 8, 0, 8),
          child: Text(field.label, style: text.titleSmall),
        );
      case FieldType.pageBreak:
        return const Divider(height: 32);
      default:
        break;
    }
    final error = errors[field.id];
    final extras = extrasBuilder?.call(field);
    return Card(
      key: fieldKeys?.putIfAbsent(field.id, GlobalKey.new),
      margin: const EdgeInsets.only(bottom: 12),
      shape: error == null
          ? null
          : RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: scheme.error, width: 1.5),
            ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(
              TextSpan(
                text: field.label,
                children: [
                  if (field.required)
                    TextSpan(
                      text: ' *',
                      style: TextStyle(color: scheme.error),
                    ),
                ],
              ),
              style: text.titleSmall,
            ),
            if (field.help != null) ...[
              const SizedBox(height: 4),
              Text(field.help!, style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
            ],
            const SizedBox(height: 12),
            if (_media.contains(field.type) && mediaInputBuilder != null)
              mediaInputBuilder!(field)
            else
              FieldInput(
                field: field,
                value: answers[field.id],
                readOnly: readOnly,
                onChanged: (v) => onAnswer(field.id, v),
              ),
            ?extras,
            if (error != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.error_outline, size: 18, color: scheme.error),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(error, style: TextStyle(color: scheme.error)),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.section);

  final FormSection section;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(section.title.isEmpty ? 'Untitled section' : section.title, style: text.titleLarge),
          if (section.description != null) Text(section.description!, style: text.bodyMedium),
        ],
      ),
    );
  }
}
