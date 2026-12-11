import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/format/persian_format.dart';
import '../../core/l10n/fa.dart';
import '../../core/l10n/labels.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_page.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/state_views.dart';
import '../auth/application/auth_controller.dart';

/// "More" tab: competition config, support config and the Owner's account.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final account = auth is AuthSignedIn ? auth.account : null;
    return AppPage(
      title: S.moreTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (account != null) ...[
            const Gap(8),
            FTileGroup(
              children: [
                FTile(
                  prefix: const CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.blueSoft,
                    child: Icon(FLucideIcons.crown, color: AppColors.blue),
                  ),
                  title: Text(
                    account.username,
                    textDirection: TextDirection.ltr,
                  ),
                  subtitle: Text(Labels.accountType(account.type)),
                  suffix: Icon(forwardIcon(context)),
                  onPress: () => context.push(Routes.profile),
                ),
              ],
            ),
          ],
          const SectionTitle(S.moreCompetition),
          FTileGroup(
            children: [
              navTile(
                context,
                title: S.tiersTitle,
                icon: FLucideIcons.trophy,
                iconColor: AppColors.orange,
                onPress: () => context.push(Routes.rankTiers),
              ),
              navTile(
                context,
                title: S.seasonsTitle,
                icon: FLucideIcons.calendar,
                iconColor: AppColors.purple,
                onPress: () => context.push(Routes.seasons),
              ),
            ],
          ),
          const SectionTitle(S.moreSupport),
          FTileGroup(
            children: [
              navTile(
                context,
                title: S.ticketCategoriesTitle,
                icon: FLucideIcons.tags,
                iconColor: AppColors.teal,
                onPress: () => context.push(Routes.ticketCategories),
              ),
            ],
          ),
          const SectionTitle(S.morePlayerApp),
          FTileGroup(
            children: [
              navTile(
                context,
                title: S.releasesTitle,
                subtitle: S.releasesSubtitle,
                icon: FLucideIcons.download,
                iconColor: AppColors.blue,
                onPress: () => context.push(Routes.appReleases),
              ),
            ],
          ),
          const SectionTitle(S.moreAccount),
          FTileGroup(
            children: [
              navTile(
                context,
                title: S.changePassword,
                icon: FLucideIcons.keyRound,
                iconColor: AppColors.green,
                onPress: () => context.push(Routes.changePassword),
              ),
              FTile(
                prefix: const Icon(FLucideIcons.logOut, color: AppColors.red),
                title: const Text(
                  S.logout,
                  style: TextStyle(color: AppColors.red),
                ),
                onPress: () => confirmLogout(context, ref),
              ),
            ],
          ),
          const SectionTitle(S.moreAbout),
          FTileGroup(
            children: [
              infoTile(
                context,
                label: S.appVersion,
                value: PersianFormat.digits(AppConfig.appVersion),
              ),
              infoTile(
                context,
                label: S.apiServer,
                value: AppConfig.normalizedBaseUrl,
                ltrValue: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> confirmLogout(BuildContext context, WidgetRef ref) async {
  final ok = await showConfirmDialog(
    context,
    title: S.logoutConfirmTitle,
    body: S.logoutConfirmBody,
    confirmLabel: S.logout,
    destructive: true,
  );
  if (ok) await ref.read(authControllerProvider.notifier).logout();
}

/// Owner profile — `GET /admin/me`.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  Object? _error;

  Future<void> _reload() async {
    try {
      await ref.read(authControllerProvider.notifier).reloadProfile();
      setState(() => _error = null);
    } catch (e) {
      setState(() => _error = e);
    }
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(_reload);
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final a = auth is AuthSignedIn ? auth.account : null;
    return AppPage(
      title: S.account,
      nested: true,
      onRefresh: _reload,
      child: a == null
          ? const LoadingView()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null) ErrorView(error: _error!, onRetry: _reload),
                FTileGroup(
                  children: [
                    infoTile(
                      context,
                      label: S.username,
                      value: a.username,
                      ltrValue: true,
                    ),
                    infoTile(
                      context,
                      label: S.email,
                      value: a.email ?? '—',
                      ltrValue: true,
                    ),
                    infoTile(
                      context,
                      label: S.accountType,
                      value: Labels.accountType(a.type),
                    ),
                    infoTile(
                      context,
                      label: S.status,
                      value: Labels.adminStatus(a.status),
                    ),
                    infoTile(
                      context,
                      label: S.lastLogin,
                      value: a.lastLoginAt == null
                          ? S.neverLoggedIn
                          : PersianFormat.dateTime(a.lastLoginAt),
                    ),
                    infoTile(
                      context,
                      label: S.createdAt,
                      value: PersianFormat.date(a.createdAt),
                    ),
                  ],
                ),
                const SectionTitle(S.adminPermissions),
                if (a.isOwner)
                  const InfoBanner(S.ownerHoldsAll, icon: FLucideIcons.crown),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final p in a.permissions)
                      FBadge(
                        variant: FBadgeVariant.secondary,
                        child: Text(Labels.permission(p)),
                      ),
                  ],
                ),
              ],
            ),
    );
  }
}
