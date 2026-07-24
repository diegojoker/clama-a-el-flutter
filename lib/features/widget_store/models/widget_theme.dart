import 'package:flutter/material.dart';

/// White text over Transparente's see-through background needs to stay
/// legible over literally any home-screen wallpaper — a single soft shadow
/// isn't enough over light backgrounds, so every Flutter surface that shows
/// Transparente text (mockup preview, Widget Store grid card, share card)
/// applies this same layered shadow: a tight dark pass plus a wider, softer
/// glow behind it.
const kTransparentTextShadows = [
  Shadow(color: Color.fromRGBO(0, 0, 0, 0.8), blurRadius: 8, offset: Offset(0, 2)),
  Shadow(color: Color.fromRGBO(0, 0, 0, 0.5), blurRadius: 16, offset: Offset(0, 0)),
];

/// Which curated collection a theme belongs to, shown as filter chips in the
/// Widget Store. `null` on [WidgetTheme.category] means "not part of any
/// collection yet" — those themes still show up under the "Todos" chip.
enum WidgetThemeCategory {
  clasica,
  naturaleza,
  acuarela,
  moderna,
  infantil;

  String get label => switch (this) {
        WidgetThemeCategory.clasica => 'Clásica',
        WidgetThemeCategory.naturaleza => 'Naturaleza',
        WidgetThemeCategory.acuarela => 'Acuarela',
        WidgetThemeCategory.moderna => 'Moderna',
        WidgetThemeCategory.infantil => 'Infantil',
      };
}

/// A calendar/holiday tag driving the Widget Store's "Sazonales" section.
/// `null` on [WidgetTheme.seasonalTag] means the theme isn't seasonal.
enum WidgetThemeSeasonalTag {
  navidad,
  pascua,
  pentecostes,
  semanaSanta,
  anoNuevo,
  diaMadres,
  diaPadres,
  diaBiblia,
  adviento;

  String get label => switch (this) {
        WidgetThemeSeasonalTag.navidad => 'Navidad',
        WidgetThemeSeasonalTag.pascua => 'Pascua',
        WidgetThemeSeasonalTag.pentecostes => 'Pentecostés',
        WidgetThemeSeasonalTag.semanaSanta => 'Semana Santa',
        WidgetThemeSeasonalTag.anoNuevo => 'Año Nuevo',
        WidgetThemeSeasonalTag.diaMadres => 'Día de las Madres',
        WidgetThemeSeasonalTag.diaPadres => 'Día de los Padres',
        WidgetThemeSeasonalTag.diaBiblia => 'Día de la Biblia',
        WidgetThemeSeasonalTag.adviento => 'Adviento',
      };
}

/// A home-screen widget visual style, mirrored 1:1 by the native
/// `WidgetThemes` Kotlin object (`android/.../widget/WidgetTheme.kt`) —
/// keep `id` and colors in sync with that file. Selecting one persists its
/// `id` to `vdd:widget_theme`; the native widget reads that key directly.
class WidgetTheme {
  final String id;
  final String name;

  /// Gracias price; 0 means free (and always unlocked).
  final int cost;
  final List<Color> gradient;
  final Color textColor;
  final Color referenceColor;

  /// Dorado Sagrado's distinguishing feature — a gold border over its
  /// otherwise-Clásico navy background.
  final bool hasGoldBorder;

  /// Transparente's defining feature — no background fill at all, so the
  /// device's own wallpaper shows through. [gradient] is unused for
  /// rendering when this is true (kept non-empty only so every theme has a
  /// valid list); previews fall back to a checkerboard/transparent look.
  final bool isTransparent;

  /// Shows a "Nuevo" badge on the Widget Store grid card.
  final bool isNew;

  /// Live Unsplash URL shown instead of [gradient] in the Flutter-side
  /// previews (Widget Store grid card, phone mockup) for the themes with a
  /// photographic native background (Jardín, Amanecer Dorado, Mar en
  /// Calma). The native widget itself never fetches this — it uses the
  /// drawable baked in at build time by `scripts/download_widget_images.sh`.
  final String? previewImageUrl;

  /// Which curated collection this belongs to — `null` for a theme not part
  /// of any collection (all 10 original themes, for now).
  final WidgetThemeCategory? category;

  /// Which holiday/date this theme is tied to — `null` for a non-seasonal
  /// theme.
  final WidgetThemeSeasonalTag? seasonalTag;

  /// A seasonal theme taken out of rotation outside its date without
  /// deleting its catalog entry — filtered out of the "Sazonales" section
  /// while `false`.
  final bool isActive;

  /// True for a theme unlocked by a spiritual milestone (e.g. a streak
  /// length) rather than purchased with gracias — shown in the "Conquistas"
  /// section instead of being offered for sale. See
  /// [achievementStreakThreshold] for how unlock progress is checked and
  /// [achievementDescription] for how it's displayed.
  final bool isAchievementLocked;

  /// User-facing unlock condition, e.g. "Desbloquea con 7 días de racha" —
  /// only meaningful when [isAchievementLocked] is true.
  final String? achievementDescription;

  /// Streak days required to unlock, when the milestone is streak-based.
  /// `null` means either not achievement-locked, or unlocked by some other
  /// milestone not yet wired up (in which case it shows as locked until a
  /// check for that milestone is added).
  final int? achievementStreakThreshold;

  /// Display order within the Widget Store — lower sorts first. The 10
  /// original themes keep their existing visual order via explicit values
  /// here rather than relying on catalog list order.
  final int sortOrder;

  const WidgetTheme({
    required this.id,
    required this.name,
    required this.cost,
    required this.gradient,
    required this.textColor,
    required this.referenceColor,
    this.hasGoldBorder = false,
    this.isTransparent = false,
    this.isNew = false,
    this.previewImageUrl,
    this.category,
    this.seasonalTag,
    this.isActive = true,
    this.isAchievementLocked = false,
    this.achievementDescription,
    this.achievementStreakThreshold,
    this.sortOrder = 0,
  });

  String get costLabel => cost == 0 ? 'Gratis' : '$cost gracias';

  /// Whether a user with [currentStreak] consecutive days has met this
  /// theme's unlock condition. Always true for non-achievement themes (they
  /// unlock via purchase instead, tracked separately in
  /// `AppStorageService.getUnlockedThemes()`). A theme with
  /// [isAchievementLocked] true but no [achievementStreakThreshold] set (a
  /// future non-streak milestone not wired up yet) stays locked.
  bool isAchievementUnlockedByStreak(int currentStreak) {
    if (!isAchievementLocked) return true;
    final threshold = achievementStreakThreshold;
    if (threshold == null) return false;
    return currentStreak >= threshold;
  }
}
