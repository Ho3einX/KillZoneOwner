import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/format/persian_format.dart';
import '../../core/l10n/fa.dart';
import '../../core/l10n/labels.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_icons.dart';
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
      maxWidth: Insets.maxFormWidth + 80,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (account != null)
            AppSection(
              children: [
                AppTile(
                  prefix: const _Avatar(),
                  title: Text(
                    account.username,
                    textDirection: TextDirection.ltr,
                    style: AppText.title3,
                  ),
                  subtitle: Text(Labels.accountType(account.type)),
                  chevron: true,
                  onPress: () => context.push(Routes.profile),
                ),
              ],
            ),
          AppSection(
            label: const Text(S.moreCompetition),
            children: [
              navTile(
                context,
                title: S.tiersTitle,
                icon: AppIcons.trophy,
                iconColor: AppColors.orange,
                onPress: () => context.push(Routes.rankTiers),
              ),
              navTile(
                context,
                title: S.seasonsTitle,
                icon: AppIcons.calendar,
                iconColor: AppColors.purple,
                onPress: () => context.push(Routes.seasons),
              ),
            ],
          ),
          AppSection(
            label: const Text(S.moreSupport),
            children: [
              navTile(
                context,
                title: S.ticketCategoriesTitle,
                icon: AppIcons.tags,
                iconColor: AppColors.teal,
                onPress: () => context.push(Routes.ticketCategories),
              ),
            ],
          ),
          AppSection(
            label: const Text(S.morePlayerApp),
            children: [
              navTile(
                context,
                title: S.releasesTitle,
                subtitle: S.releasesSubtitle,
                icon: AppIcons.download,
                iconColor: AppColors.blue,
                onPress: () => context.push(Routes.appReleases),
              ),
            ],
          ),
          AppSection(
            label: const Text(S.moreAccount),
            children: [
              navTile(
                context,
                title: S.changePassword,
                icon: AppIcons.key,
                iconColor: AppColors.green,
                onPress: () => context.push(Routes.changePassword),
              ),
              AppTile(
                prefix: const IconBadge(
                  icon: AppIcons.logout,
                  color: AppColors.red,
                ),
                title: const Text(S.logout),
                destructive: true,
                chevron: false,
                onPress: () => confirmLogout(context, ref),
              ),
            ],
          ),
          AppSection(
            label: const Text(S.moreAbout),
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

class _Avatar extends StatelessWidget {
  const _Avatar();

  @override
  Widget build(BuildContext context) => Container(
    width: 46,
    height: 46,
    decoration: const BoxDecoration(
      shape: BoxShape.circle,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFD60A), Color(0xFFFF9F0A)],
      ),
    ),
    child: const Icon(AppIcons.crown, color: AppColors.label, size: 26),
  );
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
      maxWidth: Insets.maxFormWidth + 80,
      child: a == null
          ? const LoadingView()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null) ErrorView(error: _error!, onRetry: _reload),
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 22),
                  child: Column(
                    children: [
                      const SizedBox(
                        width: 84,
                        height: 84,
                        child: FittedBox(child: _Avatar()),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        a.username,
                        textDirection: TextDirection.ltr,
                        style: AppText.title2,
                      ),
                      Text(
                        Labels.accountType(a.type),
                        style: AppText.subheadline.copyWith(
                          color: AppColors.secondaryLabel,
                        ),
                      ),
                    ],
                  ),
                ),
                AppSection(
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
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: 16,
                    bottom: 7,
                  ),
                  child: Text(
                    S.adminPermissions,
                    style: AppText.footnote.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (a.isOwner)
                  const InfoBanner(S.ownerHoldsAll, icon: AppIcons.crown),
                PermissionChips(codes: a.permissions),
              ],
            ),
    );
  }
}

/// Permission codes as small grey chips.
class PermissionChips extends StatelessWidget {
  const PermissionChips({super.key, required this.codes});

  final List<String> codes;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final p in codes)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.fillQuaternary,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(Labels.permission(p), style: AppText.footnote),
        ),
    ],
  );
}
