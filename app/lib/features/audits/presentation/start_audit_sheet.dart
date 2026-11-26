import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../auth/session_controller.dart';
import '../../forms/form_providers.dart';
import '../data/audit_repository.dart';

/// Pick a checklist and a site → creates the audit on the phone and
/// returns its id. Everything here comes from the local database.
Future<String?> showStartAuditSheet(BuildContext context) => showModalBottomSheet<String>(
  context: context,
  useRootNavigator: true, // above the tab bar, not inside the tab
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => const _StartAuditSheet(),
);

class _StartAuditSheet extends ConsumerStatefulWidget {
  const _StartAuditSheet();

  @override
  ConsumerState<_StartAuditSheet> createState() => _StartAuditSheetState();
}

class _StartAuditSheetState extends ConsumerState<_StartAuditSheet> {
  LocalForm? _form;
  SiteRow? _site;
  bool _busy = false;

  Future<void> _start() async {
    final form = _form;
    final session = ref.read(sessionProvider).value;
    final org = ref.read(currentOrgProvider);
    if (form == null || session == null || org == null) return;
    setState(() => _busy = true);
    final id = await ref
        .read(auditRepositoryProvider)
        .start(orgId: org.id, form: form, user: session.user, site: _site);
    if (mounted) Navigator.of(context).pop(id);
  }

  @override
  Widget build(BuildContext context) {
    final forms = ref.watch(localFormsProvider).value ?? const [];
    final sites = ref.watch(localSitesProvider).value ?? const [];
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Start an audit', style: text.titleLarge),
          const SizedBox(height: 16),
          if (forms.isEmpty)
            const Text(
              'No checklists on this phone yet. Connect once to download them, '
              'or ask an admin to publish one (More → Checklists).',
            )
          else ...[
            DropdownButtonFormField<LocalForm>(
              initialValue: _form,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Checklist'),
              items: [for (final f in forms) DropdownMenuItem(value: f, child: Text(f.title))],
              onChanged: (f) => setState(() => _form = f),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<SiteRow?>(
              initialValue: _site,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Site (optional)'),
              items: [
                const DropdownMenuItem(value: null, child: Text('No site')),
                for (final s in sites) DropdownMenuItem(value: s, child: Text(s.name)),
              ],
              onChanged: (s) => setState(() => _site = s),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _form == null || _busy ? null : _start,
              child: const Text('Start'),
            ),
          ],
        ],
      ),
    );
  }
}
