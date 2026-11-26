import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/formatters.dart';
import 'action_repository.dart';

/// Coloured priority label (always with text, never colour alone).
class PriorityChip extends StatelessWidget {
  const PriorityChip(this.priority, {super.key});

  final String priority;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = switch (priority) {
      'critical' || 'high' => scheme.error,
      'medium' => scheme.tertiary,
      _ => scheme.outline,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        priority[0].toUpperCase() + priority.substring(1),
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}

bool isOverdue(ActionRow a) {
  if (a.dueDate == null || a.status == ActionStatus.done) return false;
  final due = DateTime.parse(a.dueDate!);
  final today = DateTime.now();
  return due.isBefore(DateTime(today.year, today.month, today.day));
}

/// One action in a list.
class ActionTile extends StatelessWidget {
  const ActionTile({super.key, required this.action, this.onTap});

  final ActionRow action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final overdue = isOverdue(action);
    final details = [
      ActionStatus.label(action.status),
      if (action.ownerName != null) action.ownerName!,
      if (action.dueDate != null)
        '${overdue ? 'Overdue: ' : 'Due '}${formatDate(DateTime.parse(action.dueDate!))}',
    ].join(' · ');
    return ListTile(
      onTap: onTap,
      leading: Icon(
        action.status == ActionStatus.done ? Icons.check_circle : Icons.assignment_late_outlined,
        color: action.status == ActionStatus.done
            ? scheme.primary
            : (overdue ? scheme.error : null),
      ),
      title: Text(action.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(details, style: overdue ? TextStyle(color: scheme.error) : null),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          PriorityChip(action.priority),
          if (action.dirty) Text('Not uploaded', style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}
