import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/formatters.dart';
import '../../sync/sync_engine.dart';

/// Small "Synced / Syncing / Offline" indicator. Tap to sync now.
class SyncStatusChip extends ConsumerWidget {
  const SyncStatusChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(syncEngineProvider);
    final pending = ref.watch(pendingUploadsProvider).value ?? 0;
    final (IconData icon, String label) = switch (status.phase) {
      SyncPhase.syncing => (Icons.sync, 'Syncing'),
      SyncPhase.failed => (Icons.cloud_off, pending > 0 ? '$pending waiting' : 'Offline'),
      _ when pending > 0 => (Icons.cloud_upload_outlined, '$pending to upload'),
      SyncPhase.idle when status.lastSyncedAt != null => (Icons.cloud_done_outlined, 'Synced'),
      SyncPhase.idle => (Icons.cloud_queue, 'Not synced'),
    };
    final tooltip = [
      status.message ?? label,
      if (status.lastSyncedAt != null) 'Last sync: ${formatDateTime(status.lastSyncedAt!)}',
    ].join('\n');
    return Tooltip(
      message: tooltip,
      child: ActionChip(
        avatar: Icon(icon, size: 18),
        label: Text(label),
        onPressed: status.isSyncing ? null : () => ref.read(syncEngineProvider.notifier).sync(),
      ),
    );
  }
}
