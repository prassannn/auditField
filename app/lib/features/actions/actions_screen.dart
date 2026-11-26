import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/messages.dart';
import '../audits/presentation/sync_status_chip.dart';
import '../auth/session_controller.dart';
import '../sync/sync_engine.dart';
import 'action_repository.dart';
import 'action_widgets.dart';

enum _Filter { mine, toCheck, all }

/// The Actions tab: what I must fix, what I must check, everything.
class ActionsScreen extends ConsumerStatefulWidget {
  const ActionsScreen({super.key});

  @override
  ConsumerState<ActionsScreen> createState() => _ActionsScreenState();
}

class _ActionsScreenState extends ConsumerState<ActionsScreen> {
  var _filter = _Filter.mine;

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider).value;
    final org = ref.watch(currentOrgProvider);
    final actions = ref.watch(actionsProvider);
    if (session == null || org == null) return const SizedBox.shrink();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Actions'),
        actions: const [SyncStatusChip(), SizedBox(width: 8)],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SegmentedButton<_Filter>(
              segments: const [
                ButtonSegment(value: _Filter.mine, label: Text('My to-do')),
                ButtonSegment(value: _Filter.toCheck, label: Text('To check')),
                ButtonSegment(value: _Filter.all, label: Text('All')),
              ],
              selected: {_filter},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => _filter = s.single),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.read(syncEngineProvider.notifier).sync(),
              child: actions.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => EmptyState(icon: Icons.error_outline, title: errorText(e)),
                data: (all) {
                  final list = all.where((a) {
                    final can = ActionPermissions(a, session.user.id, org.role);
                    return switch (_filter) {
                      _Filter.mine =>
                        can.isOwner &&
                            a.status != ActionStatus.done &&
                            a.status != ActionStatus.submitted,
                      _Filter.toCheck => can.canVerify && a.status == ActionStatus.submitted,
                      _Filter.all => true,
                    };
                  }).toList();
                  if (list.isEmpty) {
                    return ListView(
                      children: [
                        EmptyState(
                          icon: Icons.task_alt,
                          title: switch (_filter) {
                            _Filter.mine => 'Nothing to fix right now',
                            _Filter.toCheck => 'Nothing waiting for your check',
                            _Filter.all => 'No actions yet',
                          },
                          message: 'Actions are raised from failed questions during an audit.',
                        ),
                      ],
                    );
                  }
                  return ListView(
                    children: [
                      for (final a in list)
                        ActionTile(action: a, onTap: () => context.push('/action/${a.id}')),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
