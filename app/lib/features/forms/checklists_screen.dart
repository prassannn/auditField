import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/messages.dart';
import '../auth/session_controller.dart';
import '../sync/sync_engine.dart';
import 'form_providers.dart';

/// The checklists downloaded to this phone (works offline).
class ChecklistsScreen extends ConsumerWidget {
  const ChecklistsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final forms = ref.watch(localFormsProvider);
    final isAdmin = ref.watch(currentOrgProvider)?.role.isAdmin ?? false;
    final sync = ref.watch(syncEngineProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Checklists'),
        actions: [
          if (isAdmin)
            IconButton(
              tooltip: 'Create or edit checklists',
              icon: const Icon(Icons.edit_note),
              onPressed: () => context.go('/more/checklists/builder'),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(syncEngineProvider.notifier).sync(),
        child: forms.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => EmptyState(icon: Icons.error_outline, title: errorText(e)),
          data: (list) => list.isEmpty
              ? ListView(
                  children: [
                    EmptyState(
                      icon: Icons.checklist,
                      title: sync.isSyncing ? 'Downloading checklists…' : 'No checklists yet',
                      message: isAdmin
                          ? 'Start with two ready-made examples, or build your own.'
                          : 'An admin needs to publish one. Pull down to refresh.',
                      action: isAdmin ? const _AddSamplesButton() : null,
                    ),
                  ],
                )
              : ListView(
                  children: [
                    for (final form in list)
                      ListTile(
                        leading: const Icon(Icons.checklist),
                        title: Text(form.title),
                        subtitle: Text(
                          'Version ${form.row.version} · ${form.questionCount} questions',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.go('/more/checklists/preview/${form.formId}'),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _AddSamplesButton extends ConsumerStatefulWidget {
  const _AddSamplesButton();

  @override
  ConsumerState<_AddSamplesButton> createState() => _AddSamplesButtonState();
}

class _AddSamplesButtonState extends ConsumerState<_AddSamplesButton> {
  bool _busy = false;

  Future<void> _add() async {
    setState(() => _busy = true);
    try {
      await ref.read(apiClientProvider).post<void>('/v1/forms/samples', {});
      await ref.read(syncEngineProvider.notifier).sync();
    } on Object catch (e) {
      if (mounted) showMessage(context, errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: _busy ? null : _add,
    icon: const Icon(Icons.auto_awesome),
    label: const Text('Add example checklists'),
  );
}
