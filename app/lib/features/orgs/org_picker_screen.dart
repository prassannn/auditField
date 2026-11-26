import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/presentation/auth_form.dart';
import '../auth/session_controller.dart';

/// Choose which organization to work in, or create one.
class OrgPickerScreen extends ConsumerStatefulWidget {
  const OrgPickerScreen({super.key});

  @override
  ConsumerState<OrgPickerScreen> createState() => _OrgPickerScreenState();
}

class _OrgPickerScreenState extends ConsumerState<OrgPickerScreen> with BusyForm {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider).value;
    final orgs = session?.orgs ?? const [];
    final controller = ref.read(sessionProvider.notifier);
    return AuthScaffold(
      title: 'Choose an organization',
      subtitle: orgs.isEmpty
          ? "You're not in any organization yet. Create one, or ask an admin to add ${session?.user.email ?? 'you'}."
          : 'Signed in as ${session?.user.email}.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final org in orgs)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  leading: const Icon(Icons.business_outlined),
                  title: Text(org.name),
                  subtitle: Text(org.role.label),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: busy ? null : () => run(() => controller.selectOrg(org.id)),
                ),
              ),
            ),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'New organization name'),
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 12),
          ErrorLine(error),
          FilledButton.tonal(
            onPressed: busy
                ? null
                : () {
                    final name = _name.text.trim();
                    if (name.isEmpty) return setState(() => error = 'Enter a name first.');
                    run(() => controller.createOrg(name));
                  },
            child: const Text('Create organization'),
          ),
          const SizedBox(height: 8),
          TextButton(onPressed: busy ? null : controller.logout, child: const Text('Sign out')),
        ],
      ),
    );
  }
}
