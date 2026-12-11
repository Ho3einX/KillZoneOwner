import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart'
    show
        ThemeData,
        ColorScheme,
        PageTransitionsTheme,
        NoSplash,
        TextSelectionThemeData,
        Brightness;

/// iOS dark-mode system colours (UIKit semantic tones).
abstract final class AppColors {
  // Tints.
  static const blue = Color(0xFF0A84FF);
  static const green = Color(0xFF30D158);
  static const orange = Color(0xFFFF9F0A);
  static const red = Color(0xFFFF453A);
  static const purple = Color(0xFFBF5AF2);
  static const teal = Color(0xFF64D2FF);
  static const indigo = Color(0xFF5E5CE6);
  static const pink = Color(0xFFFF375F);
  static const yellow = Color(0xFFFFD60A);
  static const mint = Color(0xFF66D4CF);
  static const gray = Color(0xFF8E8E93);

  static const blueSoft = Color(0x2E0A84FF);
  static const greenSoft = Color(0x2930D158);
  static const orangeSoft = Color(0x29FF9F0A);
  static const redSoft = Color(0x29FF453A);

  // Backgrounds (grouped style).
  static const background = Color(0xFF000000);
  static const cell = Color(0xFF1C1C1E);
  static const cellElevated = Color(0xFF2C2C2E);
  static const cellPressed = Color(0xFF2C2C2E);
  static const sidebar = Color(0xFF111113);

  // Fills.
  static const fill = Color(0x5C787880);
  static const fillSecondary = Color(0x52787880);
  static const fillTertiary = Color(0x3D767680);
  static const fillQuaternary = Color(0x2E767680);

  // Labels.
  static const label = Color(0xFFFFFFFF);
  static const secondaryLabel = Color(0x99EBEBF5);
  static const tertiaryLabel = Color(0x4DEBEBF5);
  static const quaternaryLabel = Color(0x29EBEBF5);

  // Lines.
  static const separator = Color(0x99545458);
  static const opaqueSeparator = Color(0xFF38383A);

  // Translucent bars.
  static const bar = Color(0xCC161618);
  static const barBorder = Color(0x33FFFFFF);
}

/// Type ramp after the iOS text styles, tuned for Vazirmatn (its Persian
/// glyphs run taller than SF Pro, so every size is ~2pt smaller).
abstract final class AppText {
  static const family = 'Vazirmatn';

  static const _base = TextStyle(
    fontFamily: family,
    color: AppColors.label,
    height: 1.45,
    letterSpacing: 0,
    decoration: TextDecoration.none,
  );

  static final largeTitle = _base.copyWith(
    fontSize: 30,
    fontWeight: FontWeight.w800,
    height: 1.25,
  );
  static final title1 = _base.copyWith(
    fontSize: 25,
    fontWeight: FontWeight.w800,
    height: 1.3,
  );
  static final title2 = _base.copyWith(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.35,
  );
  static final title3 = _base.copyWith(
    fontSize: 17.5,
    fontWeight: FontWeight.w700,
  );
  static final headline = _base.copyWith(
    fontSize: 15.5,
    fontWeight: FontWeight.w600,
  );
  static final body = _base.copyWith(fontSize: 15.5);
  static final callout = _base.copyWith(fontSize: 14.5);
  static final subheadline = _base.copyWith(fontSize: 13.5);
  static final footnote = _base.copyWith(
    fontSize: 12.5,
    color: AppColors.secondaryLabel,
  );
  static final caption = _base.copyWith(
    fontSize: 11.5,
    color: AppColors.secondaryLabel,
  );
  static final caption2 = _base.copyWith(
    fontSize: 10.5,
    color: AppColors.secondaryLabel,
  );

  /// Monospaced-feeling Latin for identifiers, IPs and hashes.
  static final mono = _base.copyWith(
    fontSize: 13,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

/// App themes: Cupertino is the source of truth, Material only backs the few
/// framework pieces that still look it up (text selection, scroll bars).
abstract final class AppTheme {
  static const fontFamily = AppText.family;

  static const overlayStyle = SystemUiOverlayStyle(
    statusBarColor: Color(0x00000000),
    statusBarBrightness: Brightness.dark,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: AppColors.background,
    systemNavigationBarIconBrightness: Brightness.light,
  );

  static final CupertinoThemeData cupertino = CupertinoThemeData(
    brightness: Brightness.dark,
    primaryColor: AppColors.blue,
    primaryContrastingColor: AppColors.label,
    scaffoldBackgroundColor: AppColors.background,
    barBackgroundColor: AppColors.bar,
    applyThemeToAll: true,
    textTheme: CupertinoTextThemeData(
      primaryColor: AppColors.blue,
      textStyle: AppText.body,
      actionTextStyle: AppText.body.copyWith(color: AppColors.blue),
      actionSmallTextStyle: AppText.subheadline.copyWith(color: AppColors.blue),
      navTitleTextStyle: AppText.headline,
      navLargeTitleTextStyle: AppText.largeTitle,
      navActionTextStyle: AppText.body.copyWith(color: AppColors.blue),
      tabLabelTextStyle: AppText.caption2.copyWith(
        fontWeight: FontWeight.w600,
        color: null,
      ),
      pickerTextStyle: AppText.title3.copyWith(fontWeight: FontWeight.w500),
      dateTimePickerTextStyle: AppText.title3.copyWith(
        fontWeight: FontWeight.w500,
      ),
    ),
  );

  static ThemeData material() {
    final scheme = const ColorScheme.dark(
      primary: AppColors.blue,
      onPrimary: AppColors.label,
      secondary: AppColors.blue,
      surface: AppColors.cell,
      onSurface: AppColors.label,
      error: AppColors.red,
    );
    return ThemeData(
      brightness: Brightness.dark,
      colorScheme: scheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: AppColors.background,
      splashFactory: NoSplash.splashFactory,
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.blue,
        selectionColor: AppColors.blue.withValues(alpha: 0.35),
        selectionHandleColor: AppColors.blue,
      ),
      cupertinoOverrideTheme: cupertino,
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
    );
  }
}

/// Layout constants.
abstract final class Insets {
  /// Horizontal margin of inset-grouped content on phones.
  static const page = 16.0;
  static const gap = 12.0;
  static const section = 24.0;
  static const radius = 12.0;
  static const cardRadius = 14.0;
  static const maxContentWidth = 720.0;
  static const maxFormWidth = 560.0;

  /// Sidebar instead of the tab bar from this width.
  static const wideBreakpoint = 900.0;
}

/// Size classes after iOS: compact phones, regular tablets, wide desktops.
enum SizeClass { compact, regular, wide }

extension LayoutContext on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;

  SizeClass get sizeClass {
    final w = screenWidth;
    if (w >= Insets.wideBreakpoint) return SizeClass.wide;
    if (w >= 600) return SizeClass.regular;
    return SizeClass.compact;
  }

  bool get isCompact => sizeClass == SizeClass.compact;

  /// Whether the software keyboard currently covers the bottom of the screen.
  bool get keyboardOpen => MediaQuery.viewInsetsOf(this).bottom > 0;

  /// Horizontal page margin: wider on tablets.
  double get pageMargin => switch (sizeClass) {
    SizeClass.compact => Insets.page,
    SizeClass.regular => 24,
    SizeClass.wide => 32,
  };
}
