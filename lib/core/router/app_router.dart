import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPage;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/app_releases/presentation/app_releases_screen.dart';
import '../../features/auth/application/auth_controller.dart';
import '../../features/auth/presentation/change_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/competition/presentation/rank_tiers_screen.dart';
import '../../features/competition/presentation/seasons_screen.dart';
import '../../features/competition/presentation/ticket_categories_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/more/more_screen.dart';
import '../../features/security/presentation/security_screen.dart';
import '../../features/settings/presentation/modules_screen.dart';
import '../../features/settings/presentation/settings_screens.dart';
import '../../features/settings/presentation/tools_screen.dart';
import '../../features/staff/presentation/admin_detail_screen.dart';
import '../../features/staff/presentation/role_editor_screen.dart';
import '../../features/staff/presentation/staff_screen.dart';
import 'app_shell.dart';
import 'routes.dart';

/// Bridges Riverpod auth state changes to GoRouter's refreshListenable.
class _AuthListenable extends ChangeNotifier {
  _AuthListenable(Ref ref) {
    ref.listen<AuthState>(authControllerProvider, (_, _) => notifyListeners());
  }
}

/// Pure redirect rules, exposed for tests.
String? authRedirect(AuthState auth, String location) {
  const publicPages = {Routes.login, Routes.splash, Routes.forcePassword};
  switch (auth) {
    case AuthBooting():
    case AuthBootFailed():
      return location == Routes.splash ? null : Routes.splash;
    case AuthSignedOut():
      return location == Routes.login ? null : Routes.login;
    case AuthSignedIn(:final mustChangePassword):
      if (mustChangePassword) {
        return location == Routes.forcePassword ? null : Routes.forcePassword;
      }
      return publicPages.contains(location) ? Routes.dashboard : null;
  }
}

Page<void> _page(GoRouterState state, Widget child) =>
    CupertinoPage<void>(key: state.pageKey, child: child);

final appRouterProvider = Provider<GoRouter>((ref) {
  final listenable = _AuthListenable(ref);
  ref.onDispose(listenable.dispose);
  return GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: listenable,
    redirect: (context, state) =>
        authRedirect(ref.read(authControllerProvider), state.matchedLocation),
    routes: [
      GoRoute(
        path: Routes.splash,
        pageBuilder: (c, s) => _page(s, const SplashScreen()),
      ),
      GoRoute(
        path: Routes.login,
        pageBuilder: (c, s) => _page(s, const LoginScreen()),
      ),
      GoRoute(
        path: Routes.forcePassword,
        pageBuilder: (c, s) =>
            _page(s, const ChangePasswordScreen(forced: true)),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.dashboard,
                pageBuilder: (c, s) => _page(s, const DashboardScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.staff,
                pageBuilder: (c, s) => _page(s, const StaffScreen()),
                routes: [
                  GoRoute(
                    path: 'admins/:id',
                    pageBuilder: (c, s) => _page(
                      s,
                      AdminDetailScreen(id: s.pathParameters['id']!),
                    ),
                  ),
                  GoRoute(
                    path: 'roles/new',
                    pageBuilder: (c, s) => _page(s, const RoleEditorScreen()),
                  ),
                  GoRoute(
                    path: 'roles/:id',
                    pageBuilder: (c, s) => _page(
                      s,
                      RoleEditorScreen(
                        roleId: int.tryParse(s.pathParameters['id'] ?? ''),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.security,
                pageBuilder: (c, s) => _page(s, const SecurityScreen()),
                routes: [
                  GoRoute(
                    path: 'sessions',
                    pageBuilder: (c, s) => _page(
                      s,
                      SessionsScreen(
                        accountType: s.uri.queryParameters['account_type'],
                        accountId: s.uri.queryParameters['account_id'],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.settings,
                pageBuilder: (c, s) => _page(s, const SettingsHomeScreen()),
                routes: [
                  GoRoute(
                    path: 'modules',
                    pageBuilder: (c, s) => _page(s, const ModulesScreen()),
                  ),
                  GoRoute(
                    path: 'tools',
                    pageBuilder: (c, s) => _page(s, const ToolsScreen()),
                  ),
                  GoRoute(
                    path: 'groups/:group',
                    pageBuilder: (c, s) => _page(
                      s,
                      SettingsGroupScreen(group: s.pathParameters['group']!),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.more,
                pageBuilder: (c, s) => _page(s, const MoreScreen()),
                routes: [
                  GoRoute(
                    path: 'rank-tiers',
                    pageBuilder: (c, s) => _page(s, const RankTiersScreen()),
                  ),
                  GoRoute(
                    path: 'seasons',
                    pageBuilder: (c, s) => _page(s, const SeasonsScreen()),
                  ),
                  GoRoute(
                    path: 'ticket-categories',
                    pageBuilder: (c, s) =>
                        _page(s, const TicketCategoriesScreen()),
                  ),
                  GoRoute(
                    path: 'app-releases',
                    pageBuilder: (c, s) => _page(s, const AppReleasesScreen()),
                  ),
                  GoRoute(
                    path: 'profile',
                    pageBuilder: (c, s) => _page(s, const ProfileScreen()),
                  ),
                  GoRoute(
                    path: 'change-password',
                    pageBuilder: (c, s) =>
                        _page(s, const ChangePasswordScreen()),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
