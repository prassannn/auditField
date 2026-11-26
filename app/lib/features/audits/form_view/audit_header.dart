import 'package:audit_core/audit_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/formatters.dart';
import 'tones.dart';

/// Progress bar + live score and grade, recalculated on every answer.
/// The numbers come from audit_core, the same code the server uses.
class AuditHeader extends StatelessWidget {
  const AuditHeader({super.key, required this.definition, required this.answers});

  final FormDefinition definition;
  final Answers answers;

  @override
  Widget build(BuildContext context) {
    final progress = answeredProgress(definition, answers);
    final result = evaluateAudit(definition, answers);
    final text = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${progress.answered} of ${progress.total} answered',
                    style: text.titleSmall,
                  ),
                ),
                if (result.score?.scorePercent != null && progress.answered > 0)
                  Text(formatPercent(result.score!.scorePercent!), style: text.titleMedium),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: progress.total == 0 ? 0 : progress.answered / progress.total,
            ),
            // A blank audit isn't a "Fail": show the grade once work starts.
            if (progress.answered > 0 && (result.grade != null || result.autoFailed)) ...[
              const SizedBox(height: 12),
              GradeChip(result: result),
            ],
          ],
        ),
      ),
    );
  }
}

/// "Excellent" / "Fail — auto-fail: Fire exits clear? = No".
class GradeChip extends StatelessWidget {
  const GradeChip({super.key, required this.result});

  final AuditResult result;

  @override
  Widget build(BuildContext context) {
    final grade = result.grade;
    final color = grade == null
        ? Theme.of(context).colorScheme.error
        : hexColor(grade.color, fallback: Theme.of(context).colorScheme.primary);
    final label = grade?.label ?? 'Failed';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Chip(
          avatar: Icon(
            result.autoFailed ? Icons.gpp_bad : Icons.verified_outlined,
            color: color,
            size: 18,
          ),
          label: Text(label),
          side: BorderSide(color: color),
        ),
        for (final failure in result.autoFailures)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Auto-fail: ${failure.label} → ${failure.answerLabel}',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    );
  }
}
