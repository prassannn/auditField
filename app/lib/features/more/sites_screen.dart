import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/messages.dart';
import '../auth/session_controller.dart';
import '../sync/sync_engine.dart';

/// Online admin screen for audit locations. (Inspectors get the list
/// offline from the phone's database: see the sync engine.)
final sitesAdminProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  ref.watch(currentOrgProvider);
  final list = await ref.watch(apiClientProvider).get<List<dynamic>>('/v1/sites');
  return list.cast<Map<String, dynamic>>();
});

/// After a site changes, sync so the phone's offline copy updates too.
final sitesChangedCallbackProvider = Provider<void Function()>(
  (ref) =>
      () => ref.read(syncEngineProvider.notifier).sync(),
);

class SitesScreen extends ConsumerWidget {
  const SitesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(currentOrgProvider)?.role.isAdmin ?? false;
    final sites = ref.watch(sitesAdminProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Sites')),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _edit(context, ref),
              icon: const Icon(Icons.add_location_alt_outlined),
              label: const Text('Add site'),
            )
          : null,
      body: sites.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off,
          title: 'Managing sites needs a connection',
          message: errorText(e),
          action: OutlinedButton(
            onPressed: () => ref.invalidate(sitesAdminProvider),
            child: const Text('Retry'),
          ),
        ),
        data: (list) => list.isEmpty
            ? EmptyState(
                icon: Icons.place_outlined,
                title: 'No sites yet',
                message: isAdmin
                    ? 'Add the places you audit, e.g. "Main kitchen".'
                    : 'Ask an admin to add sites.',
              )
            : ListView(
                padding: const EdgeInsets.only(bottom: 96),
                children: [
                  for (final s in list)
                    ListTile(
                      leading: const Icon(Icons.place_outlined),
                      title: Text('${s['name']}'),
                      subtitle: s['address'] == null ? null : Text('${s['address']}'),
                      onTap: isAdmin ? () => _edit(context, ref, site: s) : null,
                      trailing: isAdmin
                          ? IconButton(
                              tooltip: 'Delete site',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _delete(context, ref, s),
                            )
                          : null,
                    ),
                ],
              ),
      ),
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, {Map<String, dynamic>? site}) async {
    final body = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => _SiteDialog(site: site),
    );
    if (body == null || body['name']!.isEmpty) return;
    try {
      final api = ref.read(apiClientProvider);
      site == null
          ? await api.post<void>('/v1/sites', body)
          : await api.patch<void>('/v1/sites/${site['id']}', body);
      ref
        ..invalidate(sitesAdminProvider)
        ..read(sitesChangedCallbackProvider)();
    } on Object catch (e) {
      if (context.mounted) showMessage(context, errorText(e));
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Map<String, dynamic> site) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete "${site['name']}"?'),
        content: const Text(
          'Existing audits keep their records. New audits can no longer pick this site.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(apiClientProvider).delete('/v1/sites/${site['id']}');
      ref
        ..invalidate(sitesAdminProvider)
        ..read(sitesChangedCallbackProvider)();
    } on Object catch (e) {
      if (context.mounted) showMessage(context, errorText(e));
    }
  }
}

/// Owns its text controllers (disposed when the dialog is gone).
class _SiteDialog extends StatefulWidget {
  const _SiteDialog({this.site});

  final Map<String, dynamic>? site;

  @override
  State<_SiteDialog> createState() => _SiteDialogState();
}

class _SiteDialogState extends State<_SiteDialog> {
  late final _name = TextEditingController(text: widget.site?['name'] as String?);
  late final _address = TextEditingController(text: widget.site?['address'] as String?);

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.site == null ? 'Add site' : 'Edit site'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _name,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Name'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _address,
          decoration: const InputDecoration(labelText: 'Address (optional)'),
        ),
      ],
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
      FilledButton(
        onPressed: () =>
            Navigator.pop(context, {'name': _name.text.trim(), 'address': _address.text.trim()}),
        child: const Text('Save'),
      ),
    ],
  );
}
