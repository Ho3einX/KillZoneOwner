import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import 'core/l10n/fa.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

/// Root widget: Persian locale, forced RTL, ForUI dark theme, GoRouter.
class OwnerApp extends ConsumerWidget {
  const OwnerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final theme = AppTheme.data();
    return MaterialApp.router(
      title: '${S.appName} — ${S.appTagline}',
      debugShowCheckedModeBanner: false,
      locale: const Locale('fa', 'IR'),
      supportedLocales: const [Locale('fa', 'IR'), Locale('fa')],
      localizationsDelegates: FLocalizations.localizationsDelegates,
      theme: AppTheme.material(theme),
      themeMode: ThemeMode.dark,
      darkTheme: AppTheme.material(theme),
      routerConfig: router,
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: FTheme(
          data: theme,
          textDirection: TextDirection.rtl,
          child: FToaster(child: FTooltipGroup(child: child!)),
        ),
      ),
    );
  }
}
