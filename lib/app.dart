import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart'
    show MaterialApp, ThemeMode, GlobalMaterialLocalizations;

import 'core/l10n/fa.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

/// Root widget: Persian locale, forced RTL, iOS dark theme, GoRouter.
class OwnerApp extends ConsumerWidget {
  const OwnerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final material = AppTheme.material();
    return MaterialApp.router(
      title: '${S.appName} — ${S.appTagline}',
      debugShowCheckedModeBanner: false,
      locale: const Locale('fa', 'IR'),
      supportedLocales: const [Locale('fa', 'IR'), Locale('fa')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      theme: material,
      darkTheme: material,
      themeMode: ThemeMode.dark,
      routerConfig: router,
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: CupertinoTheme(
          data: AppTheme.cupertino,
          child: DefaultTextStyle(
            style: AppText.body,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              // Tapping outside any field dismisses the keyboard.
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                child: child!,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
