import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/actions/action_detail_screen.dart';
import '../features/actions/actions_screen.dart';
import '../features/audits/presentation/audits_screen.dart';
import '../features/audits/presentation/conduct_screen.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/builder/builder_list_screen.dart';
import '../features/builder/form_editor_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/auth/session_controller.dart';
import '../features/forms/checklists_screen.dart';
import '../features/forms/form_preview_screen.dart';
import '../features/more/members_screen.dart';
import '../features/more/more_screen.dart';
import '../features/more/sites_screen.dart';
import '../features/orgs/org_picker_screen.dart';
import '../features/reports/dashboard_screen.dart';
import '../features/shell/app_shell.dart';

/// Extra routes/tabs added by later phases plug in here.
final shellBranchesProvider = Provider<List<StatefulShellBranch>>(
  (ref) => [
    StatefulShellBranch(
      routes: [GoRoute(path: '/audits', builder: (_, _) => const AuditsScreen())],
    ),
    StatefulShellBranch(
      routes: [GoRoute(path: '/actions', builder: (_, _) => const ActionsScreen())],
    ),
    StatefulShellBranch(
      routes: [GoRoute(path: '/dashboard', builder: (_, _) => const DashboardScreen())],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: '/more',
          builder: (_, _) => const MoreScreen(),
          routes: [
            GoRoute(path: 'sites', builder: (_, _) => const SitesScreen()),
            GoRoute(path: 'members', builder: (_, _) => const MembersScreen()),
            GoRoute(
              path: 'checklists',
              builder: (_, _) => const ChecklistsScreen(),
              routes: [
                GoRoute(
                  path: 'preview/:formId',
                  builder: (_, state) => FormPreviewScreen(formId: state.pathParameters['formId']!),
                ),
                ...ref.watch(builderRoutesProvider),
              ],
            ),
          ],
        ),
      ],
    ),
  ],
);

/// Form builder routes (Phase 9) under /more/checklists.
final builderRoutesProvider = Provider<List<RouteBase>>(
  (ref) => [
    GoRoute(
      path: 'builder',
      builder: (_, _) => const BuilderListScreen(),
      routes: [
        GoRoute(
          path: ':formId',
          builder: (_, state) => FormEditorScreen(formId: state.pathParameters['formId']!),
        ),
      ],
    ),
  ],
);

/// Full-screen routes outside the tabs (e.g. conducting an audit).
final extraRoutesProvider = Provider<List<RouteBase>>(
  (ref) => [
    GoRoute(
      path: '/audit/:id',
      builder: (_, state) => ConductScreen(auditId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/action/:id',
      builder: (_, state) => ActionDetailScreen(actionId: state.pathParameters['id']!),
    ),
  ],
);

/// Navigation. The `redirect` is the gatekeeper: it runs on every
/// navigation AND whenever the session changes, and sends you where you
/// belong. Screens never navigate after sign-in/out themselves.
final routerProvider = Provider<GoRouter>((ref) {
  final sessionChanged = ValueNotifier(0);
  ref
    ..listen(sessionProvider, (_, _) => sessionChanged.value++)
    ..onDispose(sessionChanged.dispose);

  return GoRouter(
    initialLocation: '/audits',
    refreshListenable: sessionChanged,
    redirect: (context, state) {
      final session = ref.read(sessionProvider);
      final here = state.matchedLocation;
      const publicPages = {'/login', '/register'};

      if (session.isLoading && !session.hasValue) return here == '/splash' ? null : '/splash';
      final current = session.value;
      if (current == null) return publicPages.contains(here) ? null : '/login';
      if (current.currentOrg == null) return here == '/orgs' ? null : '/orgs';
      if (publicPages.contains(here) || here == '/splash' || here == '/orgs') return '/audits';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
      GoRoute(path: '/orgs', builder: (_, _) => const OrgPickerScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: ref.watch(shellBranchesProvider),
      ),
      ...ref.watch(extraRoutesProvider),
    ],
  );
});

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
