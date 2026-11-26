import 'package:audit_core/audit_core.dart';
import 'package:material_ui/material_ui.dart';

/// Under a question: the inspector's comment, plus reminders of what a
/// FAILED answer still needs (photo / comment / corrective action).
/// Photos and actions plug in through [children] (later phases).
class EvidenceExtras extends StatelessWidget {
  const EvidenceExtras({
    super.key,
    required this.field,
    required this.value,
    required this.evidence,
    required this.onChanged,
    this.readOnly = false,
    this.missing = const [],
    this.children = const [],
  });

  /// What a FAILED answer still needs, e.g. ['a photo'] (from audit_core).
  final List<String> missing;

  final AuditField field;
  final Object? value;
  final FieldEvidence evidence;
  final ValueChanged<FieldEvidence> onChanged;
  final bool readOnly;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final needs = missing;
    final showComment = field.allowComment && (!readOnly || (evidence.comment ?? '').isNotEmpty);
    if (!showComment && children.isEmpty && needs.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (needs.isNotEmpty && !readOnly)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Failed: still needs ${needs.join(' and ')}.',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ...children,
          if (showComment)
            _CommentBox(
              comment: evidence.comment,
              readOnly: readOnly,
              onChanged: (text) => onChanged(
                FieldEvidence(
                  comment: text.trim().isEmpty ? null : text,
                  photoAttachmentIds: evidence.photoAttachmentIds,
                  action: evidence.action,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CommentBox extends StatefulWidget {
  const _CommentBox({required this.comment, required this.readOnly, required this.onChanged});

  final String? comment;
  final bool readOnly;
  final ValueChanged<String> onChanged;

  @override
  State<_CommentBox> createState() => _CommentBoxState();
}

class _CommentBoxState extends State<_CommentBox> {
  late final _controller = TextEditingController(text: widget.comment);
  late bool _open = (widget.comment ?? '').isNotEmpty;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_open) {
      return TextButton.icon(
        onPressed: widget.readOnly ? null : () => setState(() => _open = true),
        icon: const Icon(Icons.comment_outlined),
        label: const Text('Add comment'),
      );
    }
    return TextField(
      controller: _controller,
      readOnly: widget.readOnly,
      autofocus: (widget.comment ?? '').isEmpty,
      minLines: 1,
      maxLines: 4,
      textCapitalization: TextCapitalization.sentences,
      decoration: const InputDecoration(labelText: 'Comment', isDense: true),
      onChanged: widget.onChanged,
    );
  }
}
