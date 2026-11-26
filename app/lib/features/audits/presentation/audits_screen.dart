import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/formatters.dart';
import '../../../core/widgets/messages.dart';
import '../../auth/session_controller.dart';
import '../../sync/sync_engine.dart';
import '../data/audit_repository.dart';
import '../form_view/tones.dart';
import 'start_audit_sheet.dart';
import 'sync_status_chip.dart';

final auditsProvider = StreamProvider.autoDispose<List<LocalAudit>>((ref) {
  final orgId = ref.watch(currentOrgProvider)?.id ?? '';
  return ref.watch(auditRepositoryProvider).watchAll(orgId);
});

/// The Audits tab: work in progress first, then finished audits.
class AuditsScreen extends ConsumerWidget {
  const AuditsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audits = ref.watch(auditsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Audits'),
        actions: const [SyncStatusChip(), SizedBox(width: 8)],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final id = await showStartAuditSheet(context);
          if (id != null && context.mounted) unawaited(context.push('/audit/$id'));
        },
        icon: const Icon(Icons.add),
        label: const Text('Start audit'),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(syncEngineProvider.notifier).sync(),
        child: audits.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => EmptyState(icon: Icons.error_outline, title: errorText(e)),
          data: (list) {
            if (list.isEmpty) {
              return ListView(
                children: const [
                  EmptyState(
                    icon: Icons.fact_check_outlined,
                    title: 'No audits yet',
                    message: 'Tap "Start audit" to begin. It works without a connection.',
                  ),
                ],
              );
            }
            final open = list.where((a) => !a.isSubmitted).toList();
            final done = list.where((a) => a.isSubmitted).toList();
            return ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                if (open.isNotEmpty) ...[
                  const _Heading('In progress'),
                  for (final a in open) _AuditTile(audit: a),
                ],
                if (done.isNotEmpty) ...[
                  const _Heading('Submitted'),
                  for (final a in done) _AuditTile(audit: a),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
  );
}

class _AuditTile extends StatelessWidget {
  const _AuditTile({required this.audit});

  final LocalAudit audit;

  @override
  Widget build(BuildContext context) {
    final row = audit.row;
    final scheme = Theme.of(context).colorScheme;
    final progress = audit.progress;
    final subtitle = [
      row.siteName ?? 'No site',
      if (audit.isSubmitted && row.submittedAt != null)
        formatDateTime(row.submittedAt!)
      else
        '${progress.answered}/${progress.total} answered',
    ].join(' · ');
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: scheme.secondaryContainer,
        child: Icon(
          audit.isSubmitted ? Icons.task_alt : Icons.edit_note,
          color: scheme.onSecondaryContainer,
        ),
      ),
      title: Text(row.formTitle),
      subtitle: Text(subtitle),
      trailing: audit.isSubmitted
          ? _GradeBadge(row: row)
          : row.dirty
          ? null
          : const Icon(Icons.cloud_done_outlined, size: 18),
      onTap: () => context.push('/audit/${row.id}'),
    );
  }
}

class _GradeBadge extends StatelessWidget {
  const _GradeBadge({required this.row});

  final AuditRow row;

  @override
  Widget build(BuildContext context) {
    final label = row.gradeLabel;
    final percent = row.scorePercent;
    final color = label == null
        ? Theme.of(context).colorScheme.outline
        : hexColor(row.gradeColor ?? '', fallback: Theme.of(context).colorScheme.primary);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (percent != null)
          Text(formatPercent(percent), style: Theme.of(context).textTheme.titleSmall),
        if (label != null)
          Text(
            label,
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
        if (row.dirty) Text('Not uploaded', style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}
