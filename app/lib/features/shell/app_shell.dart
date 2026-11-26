import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

import '../sync/sync_engine.dart';

/// true whenever the phone (re)gains a network. Tests replace it.
final connectivityChangesProvider = Provider<Stream<bool>>(
  (ref) => Connectivity().onConnectivityChanged.map(
    (results) => results.any((r) => r != ConnectivityResult.none),
  ),
);

/// Bottom navigation for the 4 main tabs. `StatefulNavigationShell` (from
/// go_router) keeps each tab's screen and scroll position alive.
///
/// It also starts a sync when the app opens and whenever it comes back to
/// the foreground (e.g. after the inspector used the camera or another app).
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  late final AppLifecycleListener _lifecycle;
  StreamSubscription<bool>? _network;
  Timer? _retry;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _sync);
    _network = ref.read(connectivityChangesProvider).listen((online) {
      if (online) _sync();
    });
    // Work waiting to upload? Try again every 2 minutes.
    _retry = Timer.periodic(const Duration(minutes: 2), (_) {
      if ((ref.read(pendingUploadsProvider).value ?? 0) > 0) _sync();
    });
    // After the first frame: providers can't be changed during a build.
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  void _sync() {
    if (mounted) ref.read(syncEngineProvider.notifier).sync();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _network?.cancel();
    _retry?.cancel();
    super.dispose();
  }

  StatefulNavigationShell get shell => widget.shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        // Tapping the current tab again goes back to its first screen.
        onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check),
            label: 'Audits',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_late_outlined),
            selectedIcon: Icon(Icons.assignment_late),
            label: 'Actions',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'Dashboard',
          ),
          NavigationDestination(icon: Icon(Icons.menu), label: 'More'),
        ],
      ),
    );
  }
}

/// Temporary content for tabs built in later phases.
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({super.key, required this.title, required this.phase});

  final String title;
  final String phase;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(child: Text('$title arrives in $phase.')),
    );
  }
}
