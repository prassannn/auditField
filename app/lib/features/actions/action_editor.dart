import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import 'action_repository.dart';
import 'members_cache.dart';

/// Create or edit an action. Returns the details, or null if cancelled.
Future<ActionDetails?> showActionEditor(BuildContext context, {ActionDetails? initial}) =>
    showModalBottomSheet<ActionDetails>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => _ActionEditor(initial: initial),
    );

class _ActionEditor extends ConsumerStatefulWidget {
  const _ActionEditor({this.initial});

  final ActionDetails? initial;

  @override
  ConsumerState<_ActionEditor> createState() => _ActionEditorState();
}

class _ActionEditorState extends ConsumerState<_ActionEditor> {
  late final _title = TextEditingController(text: widget.initial?.title);
  late final _description = TextEditingController(text: widget.initial?.description);
  late String _priority = widget.initial?.priority ?? 'medium';
  late String? _ownerId = widget.initial?.ownerId;
  late String? _due = widget.initial?.dueDate;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  void _save(List<Member> members) {
    if (_title.text.trim().isEmpty) {
      setState(() => _error = 'Say what needs to be fixed.');
      return;
    }
    final owner = members.where((m) => m.id == _ownerId).firstOrNull;
    Navigator.pop(
      context,
      ActionDetails(
        title: _title.text.trim(),
        description: _description.text.trim().isEmpty ? null : _description.text.trim(),
        priority: _priority,
        ownerId: owner?.id,
        ownerName: owner?.name,
        dueDate: _due,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final members = ref.watch(membersCacheProvider).value ?? const <Member>[];
    final due = _due == null ? null : DateTime.parse(_due!);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.initial?.ownerId == null &&
                      widget.initial?.dueDate == null &&
                      widget.initial?.description == null
                  ? 'Corrective action'
                  : 'Edit action',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _title,
              autofocus: widget.initial == null,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: 'What needs to be fixed?', errorText: _error),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _description,
              minLines: 2,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Details (optional)'),
            ),
            const SizedBox(height: 16),
            Text('Priority', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: [
                for (final p in priorities)
                  ButtonSegment(value: p, label: Text(p[0].toUpperCase() + p.substring(1))),
              ],
              selected: {_priority},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => _priority = s.single),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String?>(
              initialValue: members.any((m) => m.id == _ownerId) ? _ownerId : null,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Owner',
                helperText: members.isEmpty ? 'Connect once to load the member list.' : null,
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('Not assigned yet')),
                for (final m in members) DropdownMenuItem(value: m.id, child: Text(m.name)),
              ],
              onChanged: (v) => setState(() => _ownerId = v),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: due ?? DateTime.now().add(const Duration(days: 7)),
                  firstDate: DateTime.now().subtract(const Duration(days: 1)),
                  lastDate: DateTime.now().add(const Duration(days: 730)),
                );
                if (picked != null) setState(() => _due = isoDate(picked));
              },
              icon: const Icon(Icons.event),
              label: Text(due == null ? 'Set a due date' : 'Due ${formatDate(due)}'),
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: () => _save(members), child: const Text('Save action')),
          ],
        ),
      ),
    );
  }
}
