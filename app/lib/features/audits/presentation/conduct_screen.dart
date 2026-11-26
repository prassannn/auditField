import 'dart:async';

import 'package:audit_core/audit_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/back_or_home.dart';

import 'package:printing/printing.dart';

import '../../../core/formatters.dart';
import '../../../core/widgets/messages.dart';
import '../../actions/action_repository.dart';
import '../../actions/audit_actions.dart';
import '../../reports/audit_pdf.dart';
import '../data/attachment_repository.dart';
import '../../sync/sync_engine.dart';
import '../conduct_controller.dart';
import '../data/audit_repository.dart';
import '../form_view/audit_header.dart';
import '../form_view/form_fill_view.dart';
import 'media_inputs.dart';
import 'evidence_extras.dart';

/// Fill in an audit (or read a submitted one). Everything is saved on the
/// phone as you go; the sync engine uploads it later.
class ConductScreen extends ConsumerStatefulWidget {
  const ConductScreen({super.key, required this.auditId});

  final String auditId;

  @override
  ConsumerState<ConductScreen> createState() => _ConductScreenState();
}

class _ConductScreenState extends ConsumerState<ConductScreen> {
  final _fieldKeys = <String, GlobalKey>{};
  bool _submitting = false;

  ConductController get _controller => ref.read(conductControllerProvider(widget.auditId).notifier);

  void _scrollTo(String fieldId) {
    final context = _fieldKeys[fieldId]?.currentContext;
    if (context != null) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 300),
        alignment: 0.1,
      );
    }
  }

  Future<void> _submit(ConductState state) async {
    final preview = evaluateAudit(state.definition, state.answers);
    setState(() => _submitting = true);
    try {
      // Check first, so the inspector sees problems before the final question.
      final errors = {
        for (final e in validateAnswers(
          state.definition,
          state.answers,
          evidence: state.evidence,
          realPhotoIds: state.realPhotoIds,
          actionFieldIds: _controller.actionFieldIds,
        ))
          e.fieldId: e.message,
      };
      if (errors.isNotEmpty) {
        await _controller.submit(); // records the errors on screen
        if (!mounted) return;
        showMessage(
          context,
          '${errors.length} ${errors.length == 1 ? 'question needs' : 'questions need'} attention.',
        );
        _scrollTo(errors.keys.first);
        return;
      }
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Submit this audit?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (preview.scorePercent != null)
                Text('Score: ${formatPercent(preview.scorePercent!)}'),
              if (preview.grade != null) Text('Grade: ${preview.grade!.label}'),
              const SizedBox(height: 8),
              const Text("You can't change answers after submitting."),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep editing'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Submit'),
            ),
          ],
        ),
      );
      if (confirmed == true) {
        await _controller.submit();
        // Upload straight away if there's a signal (no harm if there isn't).
        unawaited(ref.read(syncEngineProvider.notifier).sync());
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _sharePdf(ConductState state) async {
    try {
      final actions = await ref.read(auditActionsProvider(widget.auditId).future);
      final bytes = await buildAuditPdf(
        audit: state.audit,
        actions: actions,
        loadImage: (id) => ref.read(attachmentBytesProvider(id).future),
        theme: await pdfTheme(rootBundle.load),
      );
      final row = state.audit.row;
      final date = isoDate(row.submittedAt ?? row.startedAt);
      await Printing.sharePdf(
        bytes: bytes,
        filename: '${row.formTitle} $date.pdf'.replaceAll('/', '-'),
      );
    } on Object catch (e) {
      if (mounted) showMessage(context, 'Could not create the PDF: ${errorText(e)}');
    }
  }

  Future<void> _discard() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard this audit?'),
        content: const Text('Its answers will be deleted from this phone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Discard')),
        ],
      ),
    );
    if (ok != true) return;
    final deleted = await ref.read(auditRepositoryProvider).discard(widget.auditId);
    if (!mounted) return;
    if (deleted) {
      context.pop();
    } else {
      showMessage(context, 'Already uploaded: it can no longer be discarded.');
    }
  }

  void _showSections(ConductState state) {
    final visible = visibleFieldIds(state.definition, state.answers);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => ListView(
        shrinkWrap: true,
        children: [
          for (final section in sectionProgress(state.definition, state.answers))
            ListTile(
              title: Text(section.title),
              trailing: Text('${section.answered}/${section.total}'),
              leading: Icon(
                section.answered == section.total
                    ? Icons.check_circle
                    : Icons.radio_button_unchecked,
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                final first = state.definition.sections
                    .firstWhere((s) => s.id == section.sectionId)
                    .fields
                    .firstWhere((f) => visible.contains(f.id));
                _scrollTo(first.id);
              },
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(conductControllerProvider(widget.auditId));
    // The phone's back key never dead-ends either (see BackOrHome).
    return BackKeyToHome(
      fallback: '/audits',
      child: async.when(
        loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (e, _) => Scaffold(
          appBar: AppBar(leading: const BackOrHome(fallback: '/audits')),
          body: EmptyState(icon: Icons.error_outline, title: errorText(e)),
        ),
        data: (state) {
          final row = state.audit.row;
          final readOnly = state.readOnly;
          return Scaffold(
            appBar: AppBar(
              leading: const BackOrHome(fallback: '/audits'),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(row.formTitle),
                  Text(row.siteName ?? 'No site', style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
              actions: [
                if (readOnly)
                  IconButton(
                    tooltip: 'Share PDF report',
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    onPressed: () => _sharePdf(state),
                  ),
                IconButton(
                  tooltip: 'Jump to section',
                  icon: const Icon(Icons.toc),
                  onPressed: () => _showSections(state),
                ),
                if (!readOnly)
                  PopupMenuButton<String>(
                    onSelected: (_) => _discard(),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'discard', child: Text('Discard audit')),
                    ],
                  ),
              ],
            ),
            body: FormFillView(
              definition: state.definition,
              answers: state.answers,
              errors: state.errors,
              readOnly: readOnly,
              fieldKeys: _fieldKeys,
              header: Column(
                children: [
                  if (row.syncError != null)
                    _SyncProblem(auditId: widget.auditId, error: row.syncError!),
                  if (readOnly)
                    _ResultCard(audit: state.audit)
                  else
                    AuditHeader(definition: state.definition, answers: state.answers),
                ],
              ),
              onAnswer: _controller.setAnswer,
              mediaInputBuilder: (field) =>
                  MediaInput(auditId: widget.auditId, field: field, state: state),
              extrasBuilder: (field) => EvidenceExtras(
                field: field,
                value: state.answers[field.id],
                evidence: state.evidence[field.id] ?? const FieldEvidence(),
                readOnly: readOnly,
                onChanged: (e) => _controller.setEvidence(field.id, e),
                missing: missingFailEvidence(
                  field,
                  state.answers[field.id],
                  evidence: state.evidence,
                  realPhotoIds: state.realPhotoIds,
                  actionFieldIds: _controller.actionFieldIds,
                ),
                children: [
                  EvidencePhotos(auditId: widget.auditId, field: field, state: state),
                  AuditActions(auditId: widget.auditId, field: field, state: state),
                ],
              ),
            ),
            bottomNavigationBar: readOnly
                ? null
                : SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      child: FilledButton.icon(
                        onPressed: _submitting ? null : () => _submit(state),
                        icon: const Icon(Icons.send),
                        label: const Text('Submit audit'),
                      ),
                    ),
                  ),
          );
        },
      ),
    );
  }
}

/// Shown at the top of a submitted audit.
class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.audit});

  final LocalAudit audit;

  @override
  Widget build(BuildContext context) {
    final row = audit.row;
    final result = evaluateAudit(audit.definition, audit.answers);
    final text = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Submitted ${row.submittedAt == null ? '' : formatDateTime(row.submittedAt!)}',
              style: text.titleSmall,
            ),
            Text('by ${row.createdByName}', style: text.bodySmall),
            if (result.scorePercent != null) ...[
              const SizedBox(height: 8),
              Text('Score ${formatPercent(result.scorePercent!)}', style: text.headlineSmall),
            ],
            if (result.grade != null || result.autoFailed) ...[
              const SizedBox(height: 8),
              GradeChip(result: result),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(row.dirty ? Icons.cloud_upload_outlined : Icons.cloud_done_outlined, size: 18),
                const SizedBox(width: 6),
                Text(row.dirty ? 'Waiting to upload' : 'Uploaded'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown when uploading this audit failed for a reason other than "no signal".
class _SyncProblem extends ConsumerStatefulWidget {
  const _SyncProblem({required this.auditId, required this.error});

  final String auditId;
  final String error;

  @override
  ConsumerState<_SyncProblem> createState() => _SyncProblemState();
}

class _SyncProblemState extends ConsumerState<_SyncProblem> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
      // Reload the screen from the database (answers may have changed).
      ref.invalidate(conductControllerProvider(widget.auditId));
    } on Object catch (e) {
      if (mounted) showMessage(context, errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sync = ref.read(syncEngineProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final conflict = widget.error == 'conflict';
    return Card(
      color: scheme.errorContainer,
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              conflict
                  ? 'This audit was also changed somewhere else.'
                  : 'Upload problem: ${widget.error}',
              style: TextStyle(color: scheme.onErrorContainer, fontWeight: FontWeight.w600),
            ),
            if (conflict) ...[
              const SizedBox(height: 4),
              Text(
                'Keep the answers on this phone, or replace them with the latest saved version?',
                style: TextStyle(color: scheme.onErrorContainer),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  FilledButton(
                    onPressed: _busy ? null : () => _run(() => sync.keepMine(widget.auditId)),
                    child: const Text('Keep mine'),
                  ),
                  OutlinedButton(
                    onPressed: _busy ? null : () => _run(() => sync.useTheirs(widget.auditId)),
                    child: const Text('Use theirs'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
