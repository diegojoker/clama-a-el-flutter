import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  /// Builds a [ThemeData] from the *current* [AppColors] tokens. Call this
  /// again whenever [ThemeController]'s mode changes (see `app.dart`) —
  /// `AppColors`'s neutral getters will reflect the new palette.
  static ThemeData get current {
    final base = ThemeData(
      brightness: AppColors.brightness,
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: AppColors.brightness,
        primary: AppColors.primary,
        secondary: AppColors.accent,
        surface: AppColors.background,
      ),
      fontFamily: GoogleFonts.inter().fontFamily,
    );
    return base.copyWith(
      // The +20% size / weight-floor scaling for the app's 40-60+ audience
      // lives in AppTextStyles, which every screen in this app actually
      // uses for its text — not here. (TextTheme.apply(fontSizeFactor: ...)
      // was tried here too, but it throws for any base TextStyle with a
      // null fontSize, which crashes the very first frame.)
      textTheme: GoogleFonts.interTextTheme(base.textTheme).apply(
        bodyColor: AppColors.foreground,
        displayColor: AppColors.foreground,
      ),
    );
  }
}
