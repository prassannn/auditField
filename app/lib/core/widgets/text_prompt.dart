import 'package:material_ui/material_ui.dart';

/// Asks for one line of text. Returns null when cancelled.
///
/// The dialog is its own StatefulWidget so IT owns (and disposes) the
/// TextEditingController. Disposing the controller right after `showDialog`
/// returns is a classic bug: the dialog is still animating closed and still
/// draws the text field.
Future<String?> promptText(
  BuildContext context, {
  required String title,
  String? label,
  String? initial,
  String confirmLabel = 'OK',
}) => showDialog<String>(
  context: context,
  builder: (_) =>
      _TextPrompt(title: title, label: label, initial: initial, confirmLabel: confirmLabel),
);

class _TextPrompt extends StatefulWidget {
  const _TextPrompt({required this.title, this.label, this.initial, required this.confirmLabel});

  final String title;
  final String? label;
  final String? initial;
  final String confirmLabel;

  @override
  State<_TextPrompt> createState() => _TextPromptState();
}

class _TextPromptState extends State<_TextPrompt> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      controller: _controller,
      autofocus: true,
      decoration: InputDecoration(labelText: widget.label),
      onSubmitted: (v) => Navigator.pop(context, v),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
      FilledButton(
        onPressed: () => Navigator.pop(context, _controller.text),
        child: Text(widget.confirmLabel),
      ),
    ],
  );
}
