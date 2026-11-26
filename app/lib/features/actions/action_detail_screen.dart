import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/back_or_home.dart';

import '../../core/database/app_database.dart';
import '../../core/formatters.dart';
import '../../core/widgets/text_prompt.dart';
import '../audits/data/attachment_repository.dart';
import '../audits/presentation/media_inputs.dart';
import '../auth/session_controller.dart';
import '../sync/sync_engine.dart';
import 'action_editor.dart';
import 'action_repository.dart';
import 'action_widgets.dart';

final _proofPhotosProvider = FutureProvider.autoDispose.family<List<AttachmentInfo>, String>(
  (ref, actionId) => ref.watch(attachmentRepositoryProvider).listForAction(actionId),
);

class ActionDetailScreen extends ConsumerWidget {
  const ActionDetailScreen({super.key, required this.actionId});

  final String actionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final action = ref.watch(actionProvider(actionId)).value;
    final session = ref.watch(sessionProvider).value;
    final org = ref.watch(currentOrgProvider);
    if (action == null || session == null || org == null) {
      return Scaffold(
        appBar: AppBar(leading: const BackOrHome(fallback: '/actions')),
        body: const Center(child: Text('Action not found.')),
      );
    }
    final can = ActionPermissions(action, session.user.id, org.role);
    final text = Theme.of(context).textTheme;
    final repo = ref.read(actionRepositoryProvider);

    Future<void> move(String to, {String? note}) async {
      await repo.moveTo(actionId, to, note: note);
      unawaited(ref.read(syncEngineProvider.notifier).sync());
    }

    return BackKeyToHome(
      fallback: '/actions',
      child: Scaffold(
        appBar: AppBar(
          leading: const BackOrHome(fallback: '/actions'),
          title: const Text('Corrective action'),
          actions: [
            if (can.canEdit && action.status != ActionStatus.done)
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () async {
                  final details = await showActionEditor(
                    context,
                    initial: ActionDetails(
                      title: action.title,
                      description: action.description,
                      priority: action.priority,
                      ownerId: action.ownerId,
                      ownerName: action.ownerName,
                      dueDate: action.dueDate,
                    ),
                  );
                  if (details != null) await repo.updateDetails(actionId, details);
                },
              ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(action.title, style: text.headlineSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                PriorityChip(action.priority),
                Chip(label: Text(ActionStatus.label(action.status))),
              ],
            ),
            if (action.syncError != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Not accepted by the server: ${action.syncError}',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            if (action.description != null) ...[
              const SizedBox(height: 12),
              Text(action.description!),
            ],
            const Divider(height: 32),
            _Row('From audit', [action.auditTitle ?? 'Audit', ?action.siteName].join(' · ')),
            _Row('Raised by', action.createdByName),
            _Row('Owner', action.ownerName ?? 'Not assigned yet'),
            if (action.dueDate != null)
              _Row('Due', formatDate(DateTime.parse(action.dueDate!)), warn: isOverdue(action)),
            if (action.sendBackReason != null && action.status == ActionStatus.inProgress)
              _Row('Sent back because', action.sendBackReason!, warn: true),
            if (action.proofNote != null) _Row('What was done', action.proofNote!),
            const SizedBox(height: 16),
            Text('Proof photos', style: text.titleSmall),
            const SizedBox(height: 8),
            _ProofPhotos(
              action: action,
              // Proof is frozen once it is sent for checking: the checker
              // judges exactly what the owner submitted.
              canAdd:
                  can.canWork &&
                  (action.status == ActionStatus.open || action.status == ActionStatus.inProgress),
            ),
            const SizedBox(height: 24),
            ..._buttons(context, action, can, move),
          ],
        ),
      ),
    );
  }

  List<Widget> _buttons(
    BuildContext context,
    ActionRow a,
    ActionPermissions can,
    Future<void> Function(String to, {String? note}) move,
  ) {
    final out = <Widget>[];
    if (can.canWork && a.status == ActionStatus.open) {
      out.add(
        OutlinedButton(
          onPressed: () => move(ActionStatus.inProgress),
          child: const Text('Start working on it'),
        ),
      );
    }
    if (can.canWork && (a.status == ActionStatus.open || a.status == ActionStatus.inProgress)) {
      out.add(
        FilledButton(
          onPressed: () async {
            final note = await promptText(
              context,
              title: 'What did you do?',
              label: 'Note for the checker',
              confirmLabel: 'Submit',
            );
            if (note == null) return;
            await move(ActionStatus.submitted, note: note.trim().isEmpty ? null : note.trim());
          },
          child: const Text('Submit as fixed'),
        ),
      );
    }
    if (can.canVerify && a.status == ActionStatus.submitted) {
      out
        ..add(
          FilledButton(
            onPressed: () => move(ActionStatus.done),
            child: const Text('Approve: it is fixed'),
          ),
        )
        ..add(
          OutlinedButton(
            onPressed: () async {
              final reason = await promptText(
                context,
                title: 'Send back',
                label: 'What still needs doing?',
                confirmLabel: 'Send back',
              );
              if (reason == null || reason.trim().isEmpty) return;
              await move(ActionStatus.inProgress, note: reason.trim());
            },
            child: const Text('Send back'),
          ),
        );
    }
    if (a.status == ActionStatus.submitted && !can.canVerify) {
      out.add(const Text('Waiting for someone else to check it.'));
    }
    return [for (final w in out) Padding(padding: const EdgeInsets.only(bottom: 8), child: w)];
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.warn = false});

  final String label;
  final String value;
  final bool warn;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 130, child: Text(label, style: Theme.of(context).textTheme.bodySmall)),
        Expanded(
          child: Text(
            value,
            style: warn ? TextStyle(color: Theme.of(context).colorScheme.error) : null,
          ),
        ),
      ],
    ),
  );
}

class _ProofPhotos extends ConsumerWidget {
  const _ProofPhotos({required this.action, required this.canAdd});

  final ActionRow action;
  final bool canAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photos = ref.watch(_proofPhotosProvider(action.id)).value ?? const [];
    final files = ref.read(attachmentRepositoryProvider);
    return PhotoStrip(
      ids: [for (final p in photos) p.id],
      limit: 10,
      readOnly: !canAdd,
      onAdd: (Uint8List bytes, String mime) async {
        await files.add(
          orgId: action.orgId,
          auditId: action.auditId,
          fieldId: action.fieldId ?? 'action',
          kind: 'action_proof',
          bytes: bytes,
          mime: mime,
          actionId: action.id,
        );
        // Mark the action as having something new to upload.
        await ref.read(actionRepositoryProvider).markChanged(action.id);
        ref.invalidate(_proofPhotosProvider(action.id));
      },
      onRemove: (id) async {
        await files.remove(id);
        ref.invalidate(_proofPhotosProvider(action.id));
      },
    );
  }
}
