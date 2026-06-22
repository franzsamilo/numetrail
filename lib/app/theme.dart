import 'package:flutter/material.dart';

import '../design/colors.dart';
import '../design/typography.dart';

ThemeData buildCodexTheme() {
  const seed = AppColors.brass500;

  return ThemeData(
    useMaterial3: false,
    brightness: Brightness.light,
    scaffoldBackgroundColor: AppColors.canvas,
    canvasColor: AppColors.canvas,
    primaryColor: AppColors.brass500,
    splashFactory: NoSplash.splashFactory,
    splashColor: Colors.transparent,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    focusColor: Colors.transparent,
    dividerColor: AppColors.ink50,
    fontFamily: AppFonts.body,
    colorScheme: const ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.coral,
      onPrimary: AppColors.paper,
      secondary: AppColors.success,
      onSecondary: AppColors.paper,
      error: AppColors.error,
      onError: AppColors.paper,
      surface: AppColors.canvas,
      onSurface: AppColors.textOnCanvas,
    ),
    textTheme: const TextTheme(
      displayLarge: AppText.displayLarge,
      displayMedium: AppText.display,
      headlineMedium: AppText.display,
      bodyLarge: AppText.body,
      bodyMedium: AppText.body,
      labelLarge: AppText.button,
    ).apply(
      // Theme defaults are only relevant for Material-side text — the app
      // mostly uses explicit AppText styles. Keep these as cream so any
      // stray default text on the leather screen background reads.
      bodyColor: AppColors.cream100,
      displayColor: AppColors.cream50,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: AppColors.ink100,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
    ),
    cardTheme: const CardThemeData(
      color: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: <TargetPlatform, PageTransitionsBuilder>{
        TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
      },
    ),
    // Unused — kept silent.
    extensions: const <ThemeExtension<dynamic>>[],
    // Avoid Material 3 surface tints anywhere they leak through.
    cardColor: AppColors.parchment200,
    primarySwatch: _brassSwatch(seed),
  );
}

MaterialColor _brassSwatch(Color base) {
  // Build a swatch so any leftover Material widget that pulls primarySwatch
  // still reads in our palette, not Material's default indigo.
  return MaterialColor(base.toARGB32(), const <int, Color>{
    50: AppColors.parchment50,
    100: AppColors.parchment100,
    200: AppColors.parchment200,
    300: AppColors.parchment300,
    400: AppColors.brass400,
    500: AppColors.brass500,
    600: AppColors.brass600,
    700: AppColors.ink50,
    800: AppColors.ink100,
    900: AppColors.ink900,
  });
}
