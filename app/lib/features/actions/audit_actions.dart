import 'package:audit_core/audit_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../audits/conduct_controller.dart';
import '../auth/session_controller.dart';
import 'action_editor.dart';
import 'action_repository.dart';
import 'action_widgets.dart';

/// Under a question: its corrective actions + "Add corrective action".
class AuditActions extends ConsumerWidget {
  const AuditActions({super.key, required this.auditId, required this.field, required this.state});

  final String auditId;
  final AuditField field;
  final ConductState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allowed = field.allowAction || (field.requireOnFail?.action ?? false);
    final actions = [
      for (final a in ref.watch(auditActionsProvider(auditId)).value ?? const [])
        if (a.fieldId == field.id) a,
    ];
    if (!allowed && actions.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final a in actions)
          Card(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            margin: const EdgeInsets.only(bottom: 8),
            child: ActionTile(action: a, onTap: () => context.push('/action/${a.id}')),
          ),
        if (allowed && !state.readOnly)
          TextButton.icon(
            onPressed: () => _add(context, ref),
            icon: const Icon(Icons.add_task),
            label: Text(actions.isEmpty ? 'Add corrective action' : 'Add another action'),
          ),
      ],
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final details = await showActionEditor(
      context,
      initial: ActionDetails(title: field.defaultActionText ?? 'Fix: ${field.label}'),
    );
    final session = ref.read(sessionProvider).value;
    if (details == null || session == null) return;
    final row = state.audit.row;
    await ref
        .read(actionRepositoryProvider)
        .create(
          orgId: row.orgId,
          auditId: auditId,
          auditTitle: row.formTitle,
          siteName: row.siteName,
          fieldId: field.id,
          user: session.user,
          details: details,
        );
  }
}
