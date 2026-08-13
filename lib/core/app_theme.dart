import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

abstract final class AppColors {
  static const black = Color(0xFF000000);
  static const surface = Color(0xFF111116);
  static const surfaceRaised = Color(0xFF181820);
  static const white = Color(0xFFFFFFFF);
  static const muted = Color(0xFF9A9AA8);
  static const magenta = Color(0xFFD90077);
  static const blue = Color(0xFF005CFF);
  static const gold = Color(0xFFD8A441);
  static const success = Color(0xFF38D996);
  static const danger = Color(0xFFFF5263);
}

abstract final class AppTheme {
  static ThemeData get dark => darkFor(AppColors.magenta);

  static ThemeData darkFor(Color accent) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: Brightness.dark,
      surface: AppColors.surface,
      error: AppColors.danger,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'Cairo',
      textTheme: const TextTheme(
        displayLarge: TextStyle(height: 1.28),
        displayMedium: TextStyle(height: 1.28),
        displaySmall: TextStyle(height: 1.3),
        headlineLarge: TextStyle(height: 1.24),
        headlineMedium: TextStyle(height: 1.26),
        headlineSmall: TextStyle(height: 1.28),
        titleLarge: TextStyle(height: 1.32),
        titleMedium: TextStyle(height: 1.34),
        titleSmall: TextStyle(height: 1.36),
        bodyLarge: TextStyle(height: 1.52),
        bodyMedium: TextStyle(height: 1.5),
        bodySmall: TextStyle(height: 1.48),
        labelLarge: TextStyle(height: 1.3),
        labelMedium: TextStyle(height: 1.3),
        labelSmall: TextStyle(height: 1.28),
      ),
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.black,
      dividerColor: Colors.white.withValues(alpha: 0.08),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.surfaceRaised,
        contentTextStyle: TextStyle(color: AppColors.white),
        behavior: SnackBarBehavior.floating,
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.05),
        labelStyle: const TextStyle(color: AppColors.muted),
        hintStyle: TextStyle(color: AppColors.white.withValues(alpha: 0.32)),
        prefixIconColor: AppColors.muted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.blue, width: 1.4),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          textStyle: const TextStyle(height: 1.25, fontWeight: FontWeight.w800),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: const TextStyle(height: 1.25, fontWeight: FontWeight.w800),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.blue.withValues(alpha: 0.18),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            color: states.contains(WidgetState.selected)
                ? AppColors.white
                : AppColors.muted,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.fuchsia: FadeForwardsPageTransitionsBuilder(),
        },
      ),
    );
  }
}
