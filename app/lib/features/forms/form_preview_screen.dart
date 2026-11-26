import 'package:audit_core/audit_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../audits/form_view/audit_header.dart';
import '../audits/form_view/form_fill_view.dart';
import 'form_providers.dart';

/// Preview of a checklist downloaded to this phone.
class FormPreviewScreen extends ConsumerWidget {
  const FormPreviewScreen({super.key, required this.formId});

  final String formId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final forms = ref.watch(localFormsProvider).value ?? const [];
    final form = forms.where((f) => f.formId == formId).firstOrNull;
    if (form == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Checklist not found.')),
      );
    }
    return DefinitionPreviewScreen(definition: form.definition);
  }
}

/// Try any checklist without saving anything: answers live only in memory,
/// but conditions, score and grade behave exactly as in a real audit.
/// Used for downloaded checklists AND for drafts in the form builder.
class DefinitionPreviewScreen extends StatefulWidget {
  const DefinitionPreviewScreen({super.key, required this.definition});

  final FormDefinition definition;

  @override
  State<DefinitionPreviewScreen> createState() => _DefinitionPreviewScreenState();
}

class _DefinitionPreviewScreenState extends State<DefinitionPreviewScreen> {
  final Answers _answers = {};

  @override
  Widget build(BuildContext context) {
    final definition = widget.definition;
    return Scaffold(
      appBar: AppBar(
        title: Text(definition.title),
        actions: [
          TextButton(
            onPressed: _answers.isEmpty ? null : () => setState(_answers.clear),
            child: const Text('Reset'),
          ),
        ],
      ),
      body: FormFillView(
        definition: definition,
        answers: _answers,
        header: Column(
          children: [
            Card(
              color: Theme.of(context).colorScheme.tertiaryContainer,
              child: const ListTile(
                leading: Icon(Icons.visibility_outlined),
                title: Text('Preview: answers are not saved'),
              ),
            ),
            const SizedBox(height: 8),
            AuditHeader(definition: definition, answers: _answers),
          ],
        ),
        onAnswer: (id, value) => setState(() {
          if (value == null) {
            _answers.remove(id);
          } else {
            _answers[id] = value;
          }
        }),
      ),
    );
  }
}
