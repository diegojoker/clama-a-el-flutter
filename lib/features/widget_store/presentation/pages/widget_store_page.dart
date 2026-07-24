import 'dart:async';

import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../data/models/verse.dart';
import '../../../../data/repositories/verse_repository.dart';
import '../../../../data/services/ad_service.dart';
import '../../../../data/services/app_storage_service.dart';
import '../../../../data/services/home_widget_service.dart';
import '../../../../shared/widgets/widget_theme_picker_sheet.dart';
import '../../data/widget_theme_catalog.dart';
import '../../models/widget_theme.dart';
import '../widgets/theme_background_renderer.dart';
import '../widgets/transparency_checkerboard.dart';
import 'widget_preview_page.dart';

const _kWidgetSteps = [
  'Mantén presionada tu pantalla de inicio',
  'Toca "Widgets"',
  'Busca "Clama a Él" y elige el tamaño que prefieras',
];

/// Distinct themes previewed this visit at/above which leaving the store
/// counts as "viewed several" for the interstitial trigger point — see
/// `_WidgetStorePageState._handleBack`.
const kWidgetStoreThemesViewedForInterstitial = 3;

/// Widget Store: preview grid of every home-screen widget theme, reachable
/// from Ajustes → Widgets, the bottom nav's Widgets tab, the Home screen's
/// "Personaliza tu widget del día" card, and Onboarding step 6. Each theme's
/// preview shows a verse matching the current mood (see
/// [VerseRepository.getVerseForMood]) — reloaded fresh every time this page
/// opens, so it always reflects the latest mood. Tapping a theme opens
/// [WidgetPreviewPage] (a phone mockup) where unlocking/applying actually
/// happens; this page just reloads its state when that pops `true`.
class WidgetStorePage extends StatefulWidget {
  const WidgetStorePage({super.key});

  @override
  State<WidgetStorePage> createState() => _WidgetStorePageState();
}

class _WidgetStorePageState extends State<WidgetStorePage> {
  final _storage = AppStorageService();
  final _verseRepository = VerseRepository();
  final _homeWidgetService = HomeWidgetService();
  final _adService = AdService();

  /// Distinct theme ids previewed this visit — see [kWidgetStoreThemesViewedForInterstitial].
  final _previewedThemeIds = <String>{};

  bool _loading = true;
  Verse? _verse;
  String? _moodLabel;
  String _selectedTheme = AppStorageService.kDefaultWidgetTheme;
  Set<String> _unlockedThemes = {AppStorageService.kDefaultWidgetTheme};
  int _gracias = 0;
  int _streak = 0;
  WidgetThemeCategory? _selectedCategory;

  List<WidgetTheme> get _catalogSorted => [...kWidgetThemes]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

  /// Regular purchasable themes — everything not seasonal and not an
  /// achievement unlock — filtered further by the category chips.
  List<WidgetTheme> get _mainThemes => _catalogSorted
      .where((t) => !t.isAchievementLocked && t.seasonalTag == null)
      .where((t) => _selectedCategory == null || t.category == _selectedCategory)
      .toList();

  /// Active seasonal themes, shown in their own section regardless of which
  /// category chip is selected.
  List<WidgetTheme> get _seasonalThemes =>
      _catalogSorted.where((t) => t.seasonalTag != null && t.isActive).toList();

  /// Milestone-unlocked themes — never for sale, shown in their own section
  /// with locked/unlocked state driven by [_streak].
  List<WidgetTheme> get _achievementThemes => _catalogSorted.where((t) => t.isAchievementLocked).toList();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final mood = await _storage.getCurrentMood();
    final results = await Future.wait([
      _verseRepository.getVerseForMood(mood),
      _storage.getWidgetTheme(),
      _storage.getUnlockedThemes(),
      _storage.getGraciasBalance(),
      _storage.getStreakCount(),
    ]);
    if (!mounted) return;
    setState(() {
      _moodLabel = mood;
      _verse = results[0] as Verse;
      _selectedTheme = results[1] as String;
      _unlockedThemes = results[2] as Set<String>;
      _gracias = results[3] as int;
      _streak = results[4] as int;
      _loading = false;
    });
    await _syncWidget();
  }

  Future<void> _syncWidget() async {
    if (_verse == null) return;
    // Preserve a temp unlock's expiry across reloads — without looking this
    // up, every sync would overwrite it with "no expiry restriction",
    // letting the native widget keep rendering a temp-unlocked theme past
    // its actual 24h window.
    final tempExpiry = await _storage.getTempUnlockExpiry(_selectedTheme);
    await _homeWidgetService.syncAll(verse: _verse!, themeId: _selectedTheme, tempUnlockExpiresAt: tempExpiry);
  }

  Future<void> _openPreview(WidgetTheme theme) async {
    _previewedThemeIds.add(theme.id);
    final applied = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => WidgetPreviewPage(theme: theme, verse: _verse!)),
    );
    if (applied != true || !mounted) return;
    _load();
  }

  /// Interstitial trigger point: leaving the store after previewing several
  /// different themes this visit — gated the same as every other trigger
  /// point via `AdService`'s cooldown/session-cap/consecutive-transition
  /// rules, so this rarely actually shows one even when the count is met.
  void _handleBack() {
    if (_previewedThemeIds.length >= kWidgetStoreThemesViewedForInterstitial) {
      unawaited(_adService.maybeShowInterstitial());
    }
    Navigator.of(context).pop();
  }

  Future<void> _addWidget() async {
    final availableThemes = kWidgetThemes
        .where((t) => t.isAchievementLocked ? t.isAchievementUnlockedByStreak(_streak) : _unlockedThemes.contains(t.id))
        .toList();
    final chosen = await showWidgetThemePicker(
      context,
      themes: availableThemes,
      selectedId: _selectedTheme,
      title: '¿Qué tema quieres usar?',
    );
    if (chosen == null || !mounted) return;
    setState(() => _selectedTheme = chosen.id);
    await _storage.setWidgetTheme(chosen.id);
    await _syncWidget();
    if (!mounted) return;

    final pinned = await _homeWidgetService.requestPin();
    if (!mounted) return;
    if (!pinned) {
      _showAddInstructions();
    }
  }

  void _showAddInstructions() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Añadir a tu pantalla', style: AppTextStyles.serif(fontSize: 18, fontWeight: FontWeight.w600)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final entry in _kWidgetSteps.asMap().entries) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      margin: const EdgeInsets.only(top: 1),
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                      child: Text(
                        '${entry.key + 1}',
                        style: AppTextStyles.sans(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(entry.value, style: AppTextStyles.sans(fontSize: 13))),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text('Entendido', style: AppTextStyles.sans(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 20, 4),
              child: Row(
                children: [
                  IconButton(
                    onPressed: _handleBack,
                    icon: Icon(Icons.arrow_back, color: AppColors.foreground),
                  ),
                  Text('Mis Widgets', style: AppTextStyles.serif(fontSize: 18, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  Icon(Icons.star, size: 14, color: AppColors.accent),
                  const SizedBox(width: 3),
                  Text(
                    '$_gracias',
                    style: AppTextStyles.sans(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.accent),
                  ),
                  const SizedBox(width: 16),
                ],
              ),
            ),
            Expanded(
              child: _loading || _verse == null
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
                      children: [
                        Text(
                          'Lleva la Palabra contigo',
                          style: AppTextStyles.serif(fontSize: 22, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _moodLabel != null
                              ? 'El versículo se adapta a tu ánimo del momento — toca un tema para verlo de cerca'
                              : 'Toca un tema para verlo de cerca',
                          style: AppTextStyles.sans(fontSize: 13, color: AppColors.mutedForeground),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          key: const Key('widget_store_category_chips'),
                          height: 36,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              _CategoryChip(
                                label: 'Todos',
                                selected: _selectedCategory == null,
                                onTap: () => setState(() => _selectedCategory = null),
                              ),
                              for (final category in WidgetThemeCategory.values)
                                Padding(
                                  padding: const EdgeInsets.only(left: 8),
                                  child: _CategoryChip(
                                    label: category.label,
                                    selected: _selectedCategory == category,
                                    onTap: () => setState(() => _selectedCategory = category),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (_mainThemes.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            child: Center(
                              child: Text(
                                'Próximamente más temas en esta colección.',
                                style: AppTextStyles.sans(fontSize: 13, color: AppColors.mutedForeground),
                              ),
                            ),
                          )
                        else
                          _ThemeGrid(
                            gridKey: const Key('widget_store_grid'),
                            themes: _mainThemes,
                            verse: _verse!,
                            selectedTheme: _selectedTheme,
                            unlockedThemes: _unlockedThemes,
                            streak: _streak,
                            onTap: _openPreview,
                          ),
                        if (_seasonalThemes.isNotEmpty) ...[
                          const SizedBox(height: 28),
                          Text(
                            'Sazonales',
                            key: const Key('widget_store_seasonal_section'),
                            style: AppTextStyles.serif(fontSize: 18, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 12),
                          _ThemeGrid(
                            gridKey: const Key('widget_store_seasonal_grid'),
                            themes: _seasonalThemes,
                            verse: _verse!,
                            selectedTheme: _selectedTheme,
                            unlockedThemes: _unlockedThemes,
                            streak: _streak,
                            onTap: _openPreview,
                          ),
                        ],
                        if (_achievementThemes.isNotEmpty) ...[
                          const SizedBox(height: 28),
                          Text(
                            'Conquistas',
                            key: const Key('widget_store_achievement_section'),
                            style: AppTextStyles.serif(fontSize: 18, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Desbloqueados con tu constancia espiritual — no se compran con gracias.',
                            style: AppTextStyles.sans(fontSize: 12, color: AppColors.mutedForeground),
                          ),
                          const SizedBox(height: 12),
                          _ThemeGrid(
                            gridKey: const Key('widget_store_achievement_grid'),
                            themes: _achievementThemes,
                            verse: _verse!,
                            selectedTheme: _selectedTheme,
                            unlockedThemes: _unlockedThemes,
                            streak: _streak,
                            onTap: _openPreview,
                          ),
                        ],
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton.icon(
                            key: const Key('widget_store_add_button'),
                            onPressed: _addWidget,
                            icon: const Icon(Icons.add_to_home_screen, size: 18, color: Colors.white),
                            label: Text(
                              'Añadir widget',
                              style: AppTextStyles.sans(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        ..._kWidgetSteps.asMap().entries.map(
                              (entry) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 20,
                                      height: 20,
                                      margin: const EdgeInsets.only(top: 1),
                                      alignment: Alignment.center,
                                      decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                                      child: Text(
                                        '${entry.key + 1}',
                                        style: AppTextStyles.sans(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(child: Text(entry.value, style: AppTextStyles.sans(fontSize: 13))),
                                  ],
                                ),
                              ),
                            ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pill-shaped, tappable category filter — "Todos" plus one per
/// [WidgetThemeCategory].
class _CategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.card,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? AppColors.primary : AppColors.border),
        ),
        child: Text(
          label,
          style: AppTextStyles.sans(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.foreground,
          ),
        ),
      ),
    );
  }
}

/// The 2-column theme grid shared by the main catalog, "Sazonales", and
/// "Conquistas" sections — each just passes a different pre-filtered
/// [themes] list. Resolves each card's locked/unlocked state itself: gracias
/// purchase for regular themes, [streak] progress for achievement ones.
class _ThemeGrid extends StatelessWidget {
  final Key gridKey;
  final List<WidgetTheme> themes;
  final Verse verse;
  final String selectedTheme;
  final Set<String> unlockedThemes;
  final int streak;
  final ValueChanged<WidgetTheme> onTap;

  const _ThemeGrid({
    required this.gridKey,
    required this.themes,
    required this.verse,
    required this.selectedTheme,
    required this.unlockedThemes,
    required this.streak,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      key: gridKey,
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 0.8,
      children: themes
          .map((theme) => _WidgetThemeCard(
                theme: theme,
                verse: verse,
                selected: theme.id == selectedTheme,
                unlocked: theme.isAchievementLocked
                    ? theme.isAchievementUnlockedByStreak(streak)
                    : unlockedThemes.contains(theme.id),
                onTap: () => onTap(theme),
              ))
          .toList(),
    );
  }
}

class _WidgetThemeCard extends StatelessWidget {
  final WidgetTheme theme;
  final Verse verse;
  final bool selected;
  final bool unlocked;
  final VoidCallback onTap;

  const _WidgetThemeCard({
    required this.theme,
    required this.verse,
    required this.selected,
    required this.unlocked,
    required this.onTap,
  });

  /// Achievement themes never show a gracias price — they're unlocked by
  /// milestone, not purchase — so this swaps in [WidgetTheme.achievementDescription]
  /// while locked, and a plain confirmation once the milestone is met.
  String get _badgeLabel {
    if (!theme.isAchievementLocked) {
      return unlocked ? theme.costLabel : '🔒 ${theme.costLabel}';
    }
    return unlocked ? 'Desbloqueado ✓' : '🔒 ${theme.achievementDescription ?? 'Bloqueado'}';
  }

  @override
  Widget build(BuildContext context) {
    // Transparente's checkerboard swatch is too light for white title/price
    // text — darken those two specifically without touching theme.textColor
    // (the verse still needs white + shadow there, to stay legible over
    // whatever real wallpaper shows through on the actual widget).
    final titleColor = theme.isTransparent ? const Color(0xFF2C1810) : theme.textColor;
    final priceColor = theme.isTransparent ? AppColors.accent : theme.textColor;
    final card = Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: selected
            ? Border.all(color: AppColors.accent, width: 2.5)
            : theme.hasGoldBorder
                ? Border.all(color: AppColors.accent, width: 1.5)
                : theme.isTransparent
                    ? Border.all(color: const Color(0xFFE8E0D5))
                    : null,
      ),
      child: Stack(
        children: [
          Positioned.fill(child: ThemeBackgroundRenderer.forTheme(theme)),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        theme.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.sans(fontSize: 12, fontWeight: FontWeight.w700, color: titleColor),
                      ),
                    ),
                    if (theme.isNew)
                      Container(
                        margin: const EdgeInsets.only(left: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(999)),
                        child: Text(
                          'Nuevo',
                          style: AppTextStyles.sans(fontSize: 8, fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                      ),
                  ],
                ),
                const Spacer(),
                Text(
                  '"${verse.text}"',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.serif(
                    fontSize: 12,
                    height: 1.3,
                    fontStyle: FontStyle.italic,
                    color: theme.textColor,
                  ).copyWith(shadows: theme.isTransparent ? kTransparentTextShadows : null),
                ),
                const SizedBox(height: 4),
                Text(
                  verse.reference,
                  style: AppTextStyles.sans(fontSize: 10, fontWeight: FontWeight.w600, color: theme.referenceColor)
                      .copyWith(shadows: theme.isTransparent ? kTransparentTextShadows : null),
                ),
                const Spacer(),
                Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: priceColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _badgeLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.sans(fontSize: 10, fontWeight: FontWeight.w700, color: priceColor),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (selected)
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
                child: const Icon(Icons.check, size: 14, color: Colors.white),
              ),
            ),
        ],
      ),
    );

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: theme.isTransparent
          ? ClipRRect(borderRadius: BorderRadius.circular(16), child: TransparencyCheckerboard(child: card))
          : card,
    );
  }
}
