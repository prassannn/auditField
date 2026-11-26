import 'package:audit_core/audit_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/messages.dart';
import '../forms/form_preview_screen.dart';
import 'builder_controller.dart';
import 'field_editor_sheet.dart';

IconData fieldTypeIcon(FieldType t) => switch (t) {
  FieldType.yesNo || FieldType.passFailNa || FieldType.compliance => Icons.rule,
  FieldType.shortText ||
  FieldType.paragraph ||
  FieldType.email ||
  FieldType.phone ||
  FieldType.url => Icons.notes,
  FieldType.number || FieldType.slider || FieldType.scale => Icons.pin_outlined,
  FieldType.temperature => Icons.thermostat,
  FieldType.dropdown ||
  FieldType.radio ||
  FieldType.multiSelect ||
  FieldType.checkboxGroup => Icons.checklist,
  FieldType.rating => Icons.star_outline,
  FieldType.date || FieldType.time => Icons.event,
  FieldType.photo => Icons.photo_camera_outlined,
  FieldType.signature => Icons.draw_outlined,
  FieldType.location => Icons.my_location,
  FieldType.barcode => Icons.qr_code_scanner,
  FieldType.instruction || FieldType.sectionHeader || FieldType.pageBreak => Icons.info_outline,
  _ => Icons.help_outline,
};

/// Edit one checklist: sections, questions (drag to reorder), scoring.
class FormEditorScreen extends ConsumerWidget {
  const FormEditorScreen({super.key, required this.formId});

  final String formId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(builderControllerProvider(formId));
    final controller = ref.read(builderControllerProvider(formId).notifier);
    return async.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: EmptyState(icon: Icons.cloud_off, title: errorText(e)),
      ),
      data: (state) {
        final issues = state.issues;
        final errors = issues.where((i) => i.isError).length;
        return PopScope(
          canPop: !state.unsaved,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop) return;
            final leave = await _confirmLeave(context);
            if (leave && context.mounted) Navigator.of(context).pop();
          },
          child: Scaffold(
            appBar: AppBar(
              // Two short lines instead of one long one: on a phone the
              // action buttons leave little room for the title.
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Editing'),
                  if (state.unsaved)
                    Text('Unsaved changes', style: Theme.of(context).textTheme.labelMedium),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: 'Preview',
                  icon: const Icon(Icons.visibility_outlined),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => DefinitionPreviewScreen(definition: state.definition),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Save draft',
                  icon: const Icon(Icons.save_outlined),
                  onPressed: state.busy || !state.unsaved
                      ? null
                      : () => _run(context, controller.save, 'Draft saved.'),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilledButton(
                    onPressed: state.busy || errors > 0
                        ? null
                        : () => _publish(context, controller),
                    child: const Text('Publish'),
                  ),
                ),
              ],
            ),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
              children: [
                if (issues.isNotEmpty) _IssuesCard(issues: issues),
                _FormInfo(state: state, controller: controller),
                for (final (index, section) in state.sections.indexed)
                  _SectionEditor(
                    key: ValueKey(section['id']),
                    formId: formId,
                    section: section,
                    index: index,
                    sectionCount: state.sections.length,
                  ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: controller.addSection,
                  icon: const Icon(Icons.playlist_add),
                  label: const Text('Add section'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<bool> _confirmLeave(BuildContext context) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Leave without saving?'),
          content: const Text('Your changes to this checklist will be lost.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep editing'),
            ),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Leave')),
          ],
        ),
      ) ??
      false;

  Future<void> _run(BuildContext context, Future<void> Function() action, String done) async {
    try {
      await action();
      if (context.mounted) showMessage(context, done);
    } on Object catch (e) {
      if (context.mounted) showMessage(context, errorText(e));
    }
  }

  Future<void> _publish(BuildContext context, BuilderController controller) async {
    try {
      final warnings = await controller.publish();
      if (!context.mounted) return;
      showMessage(
        context,
        warnings.isEmpty
            ? 'Published! Phones get it on their next sync.'
            : 'Published with ${warnings.length} warning(s).',
      );
    } on Object catch (e) {
      if (context.mounted) showMessage(context, errorText(e));
    }
  }
}

class _IssuesCard extends StatelessWidget {
  const _IssuesCard({required this.issues});

  final List<DefinitionIssue> issues;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final errors = issues.where((i) => i.isError).length;
    return Card(
      color: errors > 0 ? scheme.errorContainer : scheme.tertiaryContainer,
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: Icon(errors > 0 ? Icons.error_outline : Icons.warning_amber_rounded),
        title: Text(
          errors > 0
              ? '$errors ${errors == 1 ? 'problem blocks' : 'problems block'} publishing'
              : '${issues.length} ${issues.length == 1 ? 'warning' : 'warnings'}',
        ),
        children: [
          for (final issue in issues)
            ListTile(
              dense: true,
              leading: Icon(issue.isError ? Icons.close : Icons.info_outline, size: 18),
              title: Text(issue.message),
            ),
        ],
      ),
    );
  }
}

class _FormInfo extends StatelessWidget {
  const _FormInfo({required this.state, required this.controller});

  final BuilderState state;
  final BuilderController controller;

  @override
  Widget build(BuildContext context) {
    final json = state.json;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SyncedTextField(
              label: 'Checklist name',
              value: '${json['title'] ?? ''}',
              onChanged: (v) => controller.setFormInfo(title: v),
            ),
            const SizedBox(height: 12),
            _SyncedTextField(
              label: 'Description (optional)',
              value: '${json['description'] ?? ''}',
              onChanged: (v) => controller.setFormInfo(description: v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Score this checklist'),
              subtitle: const Text('Points per answer, a percentage and a grade'),
              value: json['scoringEnabled'] == true,
              onChanged: (v) => controller.setFormInfo(scoring: v),
            ),
            Text(
              state.currentVersion == 0
                  ? 'Not published yet'
                  : 'Published version: ${state.currentVersion}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionEditor extends ConsumerWidget {
  const _SectionEditor({
    super.key,
    required this.formId,
    required this.section,
    required this.index,
    required this.sectionCount,
  });

  final String formId;
  final Json section;
  final int index;
  final int sectionCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(builderControllerProvider(formId).notifier);
    final sectionId = section['id']! as String;
    final fields = [for (final f in section['fields'] as List) f as Json];
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: _SyncedTextField(
                    label: 'Section ${index + 1}',
                    value: '${section['title'] ?? ''}',
                    onChanged: (v) => controller.updateSection(sectionId, {'title': v}),
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (choice) => switch (choice) {
                    'up' => controller.moveSection(index, index - 1),
                    'down' => controller.moveSection(index, index + 2),
                    'weight' => _editWeight(context, controller, sectionId),
                    _ => controller.removeSection(sectionId),
                  },
                  itemBuilder: (_) => [
                    if (index > 0) const PopupMenuItem(value: 'up', child: Text('Move up')),
                    if (index < sectionCount - 1)
                      const PopupMenuItem(value: 'down', child: Text('Move down')),
                    PopupMenuItem(
                      value: 'weight',
                      child: Text('Weight: ${section['weight'] ?? 1}×'),
                    ),
                    const PopupMenuItem(value: 'delete', child: Text('Delete section')),
                  ],
                ),
              ],
            ),
            // Drag the handle to reorder questions within the section.
            ReorderableListView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              // onReorderItem gives the FINAL position (already adjusted).
              onReorderItem: (from, to) => controller.moveField(sectionId, from, to),
              children: [
                for (final (i, f) in fields.indexed)
                  ListTile(
                    key: ValueKey(f['id']),
                    contentPadding: EdgeInsets.zero,
                    leading: ReorderableDragStartListener(
                      index: i,
                      child: const Icon(Icons.drag_indicator),
                    ),
                    title: Text(
                      '${f['label']}'.isEmpty ? '(no text yet)' : '${f['label']}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Row(
                      children: [
                        Icon(fieldTypeIcon(FieldType.fromWire(f['type'])), size: 16),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            [
                              fieldTypeLabel(FieldType.fromWire(f['type'])),
                              if (f['required'] == true) 'required',
                              if (f['condition'] != null) 'conditional',
                            ].join(' · '),
                          ),
                        ),
                      ],
                    ),
                    trailing: PopupMenuButton<String>(
                      onSelected: (choice) => choice == 'copy'
                          ? controller.duplicateField(f['id']! as String)
                          : controller.removeField(f['id']! as String),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'copy', child: Text('Duplicate')),
                        PopupMenuItem(value: 'delete', child: Text('Delete')),
                      ],
                    ),
                    onTap: () =>
                        showFieldEditor(context, formId: formId, fieldId: f['id']! as String),
                  ),
              ],
            ),
            TextButton.icon(
              onPressed: () async {
                final type = await _pickType(context);
                if (type == null) return;
                final id = controller.addField(sectionId, type);
                if (context.mounted) await showFieldEditor(context, formId: formId, fieldId: id);
              },
              icon: const Icon(Icons.add),
              label: const Text('Add question'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editWeight(
    BuildContext context,
    BuilderController controller,
    String sectionId,
  ) async {
    final weight = await showDialog<double>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Section weight'),
        children: [
          for (final w in [1.0, 2.0, 3.0])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, w),
              child: Text('${w.round()}× points'),
            ),
        ],
      ),
    );
    if (weight != null) controller.updateSection(sectionId, {'weight': weight});
  }

  Future<FieldType?> _pickType(BuildContext context) => showModalBottomSheet<FieldType>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true, // keep the sheet below the status bar
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text('Add a question', style: Theme.of(context).textTheme.titleLarge),
          ),
          for (final t in builderFieldTypes)
            ListTile(
              leading: Icon(fieldTypeIcon(t)),
              title: Text(fieldTypeLabel(t)),
              onTap: () => Navigator.pop(context, t),
            ),
        ],
      ),
    ),
  );
}

/// A TextField that owns its controller but follows outside changes.
class _SyncedTextField extends StatefulWidget {
  const _SyncedTextField({required this.label, required this.value, required this.onChanged});

  final String label;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  State<_SyncedTextField> createState() => _SyncedTextFieldState();
}

class _SyncedTextFieldState extends State<_SyncedTextField> {
  late final _controller = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(_SyncedTextField old) {
    super.didUpdateWidget(old);
    if (widget.value != _controller.text) _controller.text = widget.value;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _controller,
    textCapitalization: TextCapitalization.sentences,
    decoration: InputDecoration(labelText: widget.label, isDense: true),
    onChanged: widget.onChanged,
  );
}
