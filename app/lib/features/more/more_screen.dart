import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/session_controller.dart';
import '../sync/sync_engine.dart';

/// Signing out deletes this phone's copy of everything, so first check
/// whether that would lose work that hasn't reached the server.
Future<void> _signOut(BuildContext context, WidgetRef ref) async {
  await ref.read(syncEngineProvider.notifier).sync();
  final pending = await ref.read(syncEngineProvider.notifier).pendingCount();
  if (pending > 0 && context.mounted) {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$pending ${pending == 1 ? 'audit has' : 'audits have'} not been uploaded'),
        content: const Text(
          'Signing out now deletes them from this phone. Connect to the internet first to keep them.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Stay signed in'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign out anyway'),
          ),
        ],
      ),
    );
    if (ok != true) return;
  }
  await ref.read(sessionProvider.notifier).logout();
}

/// Profile, organization, admin tools, sign out.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider).value;
    final org = ref.watch(currentOrgProvider);
    if (session == null || org == null) return const SizedBox.shrink();

    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          ListTile(
            leading: CircleAvatar(child: Text(session.user.name.characters.first.toUpperCase())),
            title: Text(session.user.name),
            subtitle: Text(session.user.email),
          ),
          ListTile(
            leading: const Icon(Icons.business_outlined),
            title: Text(org.name),
            subtitle: Text('Your role: ${org.role.label}'),
            trailing: TextButton(
              onPressed: () => ref.read(sessionProvider.notifier).switchOrg(),
              child: const Text('Switch'),
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.checklist),
            title: const Text('Checklists'),
            subtitle: const Text('Preview the checklists on this phone'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/more/checklists'),
          ),
          ListTile(
            leading: const Icon(Icons.place_outlined),
            title: const Text('Sites'),
            subtitle: Text(org.role.isAdmin ? 'Add and edit audit locations' : 'Audit locations'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/more/sites'),
          ),
          ListTile(
            leading: const Icon(Icons.group_outlined),
            title: const Text('Members'),
            subtitle: Text(
              org.role.isAdmin ? 'Add people to this organization' : 'People in this organization',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/more/members'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Sign out'),
            onTap: () => _signOut(context, ref),
          ),
        ],
      ),
    );
  }
}
