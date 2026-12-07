import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPageTransitionsBuilder;
import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

/// Extra semantic colours used alongside the ForUI palette (iOS system tones).
abstract final class AppColors {
  static const blue = Color(0xFF0A84FF);
  static const blueSoft = Color(0x260A84FF);
  static const green = Color(0xFF30D158);
  static const greenSoft = Color(0x2630D158);
  static const orange = Color(0xFFFF9F0A);
  static const orangeSoft = Color(0x26FF9F0A);
  static const red = Color(0xFFFF453A);
  static const redSoft = Color(0x26FF453A);
  static const purple = Color(0xFFBF5AF2);
  static const teal = Color(0xFF64D2FF);
}

/// Premium dark theme with an iOS-blue accent and the Vazirmatn typeface.
abstract final class AppTheme {
  static const fontFamily = 'Vazirmatn';

  static final FColors colors = FColors(
    brightness: Brightness.dark,
    systemOverlayStyle: SystemUiOverlayStyle.light,
    barrier: const Color(0x99000000),
    background: const Color(0xFF000000),
    foreground: const Color(0xFFF5F5F7),
    primary: AppColors.blue,
    primaryForeground: const Color(0xFFFFFFFF),
    secondary: const Color(0xFF2C2C2E),
    secondaryForeground: const Color(0xFFF5F5F7),
    muted: const Color(0xFF1C1C1E),
    mutedForeground: const Color(0xFF8E8E93),
    destructive: AppColors.red,
    destructiveForeground: const Color(0xFFFFFFFF),
    error: AppColors.red,
    errorForeground: const Color(0xFFFFFFFF),
    card: const Color(0xFF1C1C1E),
    border: const Color(0x24FFFFFF),
  );

  static FThemeData data({bool touch = true}) {
    final typeface = FTypeface.inherit(
      colors: colors,
      touch: touch,
      fontFamily: fontFamily,
    );
    return FThemeData(
      colors: colors,
      touch: touch,
      debugLabel: 'KILLZONE Owner Dark',
      typography: FTypography(display: typeface, body: typeface),
    );
  }

  /// Material theme derived from the ForUI theme, with Cupertino page
  /// transitions on every platform.
  static ThemeData material(FThemeData theme) {
    final base = theme.toApproximateMaterialTheme();
    return base.copyWith(
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
          TargetPlatform.fuchsia: CupertinoPageTransitionsBuilder(),
        },
      ),
      splashFactory: NoSplash.splashFactory,
      scaffoldBackgroundColor: colors.background,
    );
  }
}

/// Layout constants.
abstract final class Insets {
  static const page = 16.0;
  static const gap = 12.0;
  static const section = 24.0;
  static const radius = 16.0;
  static const maxContentWidth = 760.0;
  static const wideBreakpoint = 900.0;
}
