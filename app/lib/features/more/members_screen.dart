import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/messages.dart';
import '../auth/data/session.dart';
import '../auth/session_controller.dart';

/// Online-only admin screen: who is in the organization.
final membersProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  ref.watch(currentOrgProvider); // reload when switching org
  final list = await ref.watch(apiClientProvider).get<List<dynamic>>('/v1/members');
  return list.cast<Map<String, dynamic>>();
});

class MembersScreen extends ConsumerWidget {
  const MembersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(currentOrgProvider)?.role.isAdmin ?? false;
    final members = ref.watch(membersProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Members')),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _add(context, ref),
              icon: const Icon(Icons.person_add_alt),
              label: const Text('Add member'),
            )
          : null,
      body: members.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off,
          title: 'Members need a connection',
          message: errorText(e),
          action: OutlinedButton(
            onPressed: () => ref.invalidate(membersProvider),
            child: const Text('Retry'),
          ),
        ),
        data: (list) => ListView(
          children: [
            for (final m in list)
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text('${m['name']}'),
                subtitle: Text('${m['email']}'),
                trailing: Text(OrgRole.fromName(m['role']).label),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final result = await showDialog<(String, OrgRole)>(
      context: context,
      builder: (_) => const _AddMemberDialog(),
    );
    if (result == null || result.$1.isEmpty) return;
    try {
      await ref.read(apiClientProvider).post<void>('/v1/members', {
        'email': result.$1,
        'role': result.$2.name,
      });
      ref.invalidate(membersProvider);
    } on Object catch (e) {
      if (context.mounted) showMessage(context, errorText(e));
    }
  }
}

class _AddMemberDialog extends StatefulWidget {
  const _AddMemberDialog();

  @override
  State<_AddMemberDialog> createState() => _AddMemberDialogState();
}

class _AddMemberDialogState extends State<_AddMemberDialog> {
  final _email = TextEditingController();
  var _role = OrgRole.inspector;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Add member'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('They must have registered a FieldAudit account first.'),
        const SizedBox(height: 12),
        TextField(
          controller: _email,
          autofocus: true,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Their email'),
        ),
        const SizedBox(height: 12),
        SegmentedButton<OrgRole>(
          segments: const [
            ButtonSegment(value: OrgRole.inspector, label: Text('Inspector')),
            ButtonSegment(value: OrgRole.admin, label: Text('Admin')),
          ],
          selected: {_role},
          onSelectionChanged: (s) => setState(() => _role = s.single),
        ),
      ],
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
      FilledButton(
        onPressed: () => Navigator.pop(context, (_email.text.trim(), _role)),
        child: const Text('Add'),
      ),
    ],
  );
}
