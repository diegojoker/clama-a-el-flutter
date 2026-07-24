import 'package:flutter/material.dart';
import 'app_theme_mode.dart';

/// The 5 neutral surface tokens that vary per [AppThemeMode] (ported from
/// `:root` / `.dark` / `.sepia` in the reference app's `styles.css`).
/// Brand colors (navy primary, gold accent) stay fixed across themes —
/// see `AppColors`.
class AppPalette {
  final Color background;
  final Color foreground;
  final Color card;
  final Color mutedForeground;
  final Color border;
  final Brightness brightness;

  const AppPalette({
    required this.background,
    required this.foreground,
    required this.card,
    required this.mutedForeground,
    required this.border,
    required this.brightness,
  });

  static const light = AppPalette(
    background: Color(0xFFFAF7F2),
    foreground: Color(0xFF2C1810),
    card: Color(0xFFFFFFFF),
    mutedForeground: Color(0xFF9E8E7E),
    border: Color(0xFFE8E0D5),
    brightness: Brightness.light,
  );

  static const dark = AppPalette(
    background: Color(0xFF16283A),
    foreground: Color(0xFFF2ECDF),
    card: Color(0xFF1F3348),
    mutedForeground: Color(0xFFA9B7C2),
    border: Color(0xFF2E4356),
    brightness: Brightness.dark,
  );

  static const sepia = AppPalette(
    background: Color(0xFFF1E6C9),
    foreground: Color(0xFF4A3624),
    card: Color(0xFFF8F0DA),
    mutedForeground: Color(0xFF8A7554),
    border: Color(0xFFDCCBA0),
    brightness: Brightness.light,
  );

  static AppPalette of(AppThemeMode mode) => switch (mode) {
        AppThemeMode.light => light,
        AppThemeMode.dark => dark,
        AppThemeMode.sepia => sepia,
      };
}
