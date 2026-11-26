import 'package:audit_core/audit_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/messages.dart';
import '../../core/widgets/text_prompt.dart';
import '../auth/session_controller.dart';
import '../sync/sync_engine.dart';
import 'builder_controller.dart';

/// Admins: every checklist, drafts included (needs a connection).
class BuilderListScreen extends ConsumerWidget {
  const BuilderListScreen({super.key});

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final title = await promptText(
      context,
      title: 'New checklist',
      label: 'Name',
      confirmLabel: 'Create',
    );
    if (title == null || title.trim().isEmpty) return;
    try {
      final form = await ref.read(apiClientProvider).post<Map<String, dynamic>>('/v1/forms', {
        'definition': {
          'title': title.trim(),
          'scoringEnabled': true,
          'gradeBands': [for (final b in defaultGradeBands) b.toJson()],
          'sections': [defaultSectionJson('s_main', title: 'Section 1')],
        },
      });
      ref.invalidate(builderFormsProvider);
      if (context.mounted) await context.push('/more/checklists/builder/${form['id']}');
      ref.invalidate(builderFormsProvider);
    } on Object catch (e) {
      if (context.mounted) showMessage(context, errorText(e));
    }
  }

  Future<void> _archive(BuildContext context, WidgetRef ref, Map<String, dynamic> form) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Archive "${form['title']}"?'),
        content: const Text('Inspectors can no longer start it. Audits already done are kept.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Archive')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(apiClientProvider).delete('/v1/forms/${form['id']}');
      ref.invalidate(builderFormsProvider);
      await ref.read(syncEngineProvider.notifier).sync();
    } on Object catch (e) {
      if (context.mounted) showMessage(context, errorText(e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final forms = ref.watch(builderFormsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Form builder')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _create(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('New checklist'),
      ),
      body: forms.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off,
          title: 'The builder needs a connection',
          message: errorText(e),
          action: OutlinedButton(
            onPressed: () => ref.invalidate(builderFormsProvider),
            child: const Text('Retry'),
          ),
        ),
        data: (list) => list.isEmpty
            ? const EmptyState(icon: Icons.edit_note, title: 'No checklists yet')
            : ListView(
                padding: const EdgeInsets.only(bottom: 96),
                children: [
                  for (final f in list)
                    ListTile(
                      leading: const Icon(Icons.edit_note),
                      title: Text('${f['title']}'),
                      subtitle: Text(
                        f['currentVersion'] == 0
                            ? 'Draft: not published yet'
                            : 'Version ${f['currentVersion']}${f['hasDraftChanges'] == true ? ' · unpublished changes' : ''}',
                      ),
                      onTap: () async {
                        await context.push('/more/checklists/builder/${f['id']}');
                        ref.invalidate(builderFormsProvider);
                      },
                      trailing: IconButton(
                        tooltip: 'Archive',
                        icon: const Icon(Icons.archive_outlined),
                        onPressed: () => _archive(context, ref, f),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
