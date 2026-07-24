import 'package:flutter/material.dart';
import 'app_palette.dart';
import 'theme_controller.dart';

/// Design tokens ported from the Lovable reference (`src/styles.css`).
///
/// Brand colors (navy/gold) are fixed constants — they don't change with
/// the visual theme, matching the reference's inline hex-coded elements.
/// The 5 neutral surface tokens (background/foreground/card/
/// mutedForeground/border) delegate to [ThemeController] so switching
/// Claro/Oscuro/Sepia in Ajustes re-themes every screen that reads them.
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF1A3A5C); // deep navy
  static const Color primaryLight = Color(0xFF2A4A6C);
  static const Color primaryForeground = Color(0xFFFAF7F2);

  static const Color accent = Color(0xFFC9A84C); // gold
  static const Color accentGlow = Color(0xFFF5D97A);

  static const Color chipInactive = Color(0xFF9E8E7E);

  static const Color badgeBg = Color(0xFFFEF3C7);
  static const Color badgeText = Color(0xFF92400E);

  static AppPalette get _palette => AppPalette.of(ThemeController.instance.value);

  static Color get background => _palette.background;
  static Color get foreground => _palette.foreground;
  static Color get card => _palette.card;
  static Color get mutedForeground => _palette.mutedForeground;
  static Color get border => _palette.border;
  static Brightness get brightness => _palette.brightness;
}
