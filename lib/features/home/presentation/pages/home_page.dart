import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../../core/constants/moods.dart';
import '../../../../core/constants/temas.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../data/models/diario_entry.dart';
import '../../../../data/models/verse.dart';
import '../../../../data/repositories/verse_repository.dart';
import '../../../../data/services/ad_service.dart';
import '../../../../data/services/analytics_service.dart';
import '../../../../data/services/app_storage_service.dart';
import '../../../../data/services/home_widget_service.dart';
import '../../../../shared/widgets/verse_share_sheet.dart';
import '../../../../shared/widgets/ad_banner_widget.dart';
import '../../../../shared/widgets/mood_chip.dart';
import '../../../../shared/widgets/mood_sheet.dart';
import '../../../diario/presentation/pages/diario_page.dart';
import '../../../gracias/presentation/pages/gracias_page.dart';
import '../../../hablar/presentation/pages/hablar_page.dart';
import '../../../mood_verses/presentation/pages/mood_verses_page.dart';
import '../../../mural/presentation/pages/mural_page.dart';
import '../../../profile/presentation/pages/profile_page.dart';
import '../../../widget_store/presentation/pages/widget_store_page.dart';
import '../widgets/conversation_card.dart';
import '../widgets/mural_cta_card.dart';
import '../widgets/recent_conversations_card.dart';
import 'daily_mission_page.dart';
import '../widgets/streak_calendar.dart';
import '../widgets/temas_carousel.dart';
import '../widgets/verse_of_day_card.dart';
import '../widgets/widgets_cta_card.dart';

const kInterpretVerseGraciasCost = 1;

class HomePage extends StatefulWidget {
  /// Bumped by [RootShell] whenever the user switches back to this tab, so
  /// the recent-conversations card (and everything else) reloads without
  /// relying on `didChangeDependencies`, which never fires for an
  /// `IndexedStack` tab switch since no route/dependency actually changes.
  final ValueListenable<int>? refreshSignal;

  const HomePage({super.key, this.refreshSignal});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _verseRepository = VerseRepository();
  final _storage = AppStorageService();
  final _homeWidgetService = HomeWidgetService();
  final _adService = AdService();

  bool _loading = true;
  Verse? _verse;
  bool _verseRevealed = false;
  String _userName = 'Hijo de Dios';
  int _gracias = AppStorageService.kInitialGraciasBalance;
  String? _moodLabel;
  int _streak = 0;
  bool _dailyMissionCompletedToday = false;
  List<DiarioEntry> _recentEntries = [];
  String? _profileImagePath;

  @override
  void initState() {
    super.initState();
    _load();
    widget.refreshSignal?.addListener(_load);
  }

  @override
  void dispose() {
    widget.refreshSignal?.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final results = await Future.wait([
      _verseRepository.getVerseOfDay(),
      _storage.getUserName(),
      _storage.getGraciasBalance(),
      _storage.getCurrentMood(),
      _storage.bumpAndGetStreak(),
      _storage.isVerseRevealedToday(),
      _storage.getDiarioEntries(),
      _storage.isDailyMissionCompletedToday(),
      _storage.getProfileImagePath(),
    ]);
    if (!mounted) return;
    final streakResult = results[4] as (int, bool);
    setState(() {
      _verse = results[0] as Verse;
      _userName = results[1] as String;
      _gracias = results[2] as int;
      _moodLabel = results[3] as String?;
      _streak = streakResult.$1;
      _verseRevealed = results[5] as bool;
      _recentEntries = (results[6] as List<DiarioEntry>).take(3).toList();
      _dailyMissionCompletedToday = results[7] as bool;
      _profileImagePath = results[8] as String?;
      _loading = false;
    });
    if (streakResult.$2) {
      AnalyticsService().streakCompleted(streakResult.$1);
      // Celebrating a brand-new "1 día" streak on someone's very first-ever
      // open isn't meaningful — wait for an actual second consecutive day.
      if (streakResult.$1 >= 2) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _showStreakCelebration(streakResult.$1);
        });
      }
    }
    _homeWidgetService.syncVerse(verse: _verse!);
  }

  /// Shown once whenever the streak just bumped for a new day (see
  /// `_load`) — closing it is one of this app's interstitial trigger
  /// points, checked (and gated the same as every other trigger point) via
  /// `AdService`.
  void _showStreakCelebration(int streak) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _StreakCelebrationDialog(
        streak: streak,
        onClose: () {
          Navigator.of(ctx).pop();
          unawaited(_adService.maybeShowInterstitial());
        },
      ),
    );
  }

  Mood? get _currentMood {
    if (_moodLabel == null) return null;
    for (final m in kMoods) {
      if (m.label == _moodLabel) return m;
    }
    return null;
  }

  String get _initials {
    final parts = _userName
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'H';
    final a = parts.first.substring(0, 1);
    final b = parts.length > 1 ? parts.last.substring(0, 1) : '';
    final result = (a + b).toUpperCase();
    return result.isEmpty ? 'H' : result;
  }

  /// "Buenos días" 5h–12h, "Buenas tardes" 12h–19h, otherwise "Buenas noches".
  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) return 'Buenos días';
    if (hour >= 12 && hour < 19) return 'Buenas tardes';
    return 'Buenas noches';
  }

  Future<void> _openMoodSheet() async {
    final selected = await showMoodSheet(context, current: _moodLabel);
    if (selected == null) return;
    await _storage.setCurrentMood(selected);
    final verse = await _verseRepository.getVerseForMood(selected);
    if (!mounted) return;
    setState(() {
      _moodLabel = selected;
      _verse = verse;
    });
    _homeWidgetService.syncVerse(verse: verse);
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openHablar([String? initialText]) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => HablarPage(initialText: initialText)),
    );
    // The gracias balance and mood may have changed while on Hablar.
    if (!mounted) return;
    _load();
  }

  Future<void> _interpretVerse() async {
    final spent = await _storage.spendGracias(kInterpretVerseGraciasCost);
    if (!spent) {
      _snack('No tienes suficientes gracias para interpretar este versículo');
      return;
    }
    AnalyticsService().graciasSpent('interpret_verse');
    await _openHablar(
      'Quiero entender mejor este versículo: "${_verse!.text}" (${_verse!.reference})',
    );
  }

  Future<void> _shareVerse() async {
    await showVerseShareOptions(context, _verse!);
  }

  void _openMoodVerses(String? moodLabel) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => MoodVersesPage(moodLabel: moodLabel)),
    );
  }

  Future<void> _openTemaSession(Tema tema) async {
    final balance = await _storage.getGraciasBalance();
    if (!mounted) return;
    if (balance < kTemaSessionGraciasCost) {
      _showInsufficientGraciasDialog(tema);
      return;
    }
    final spent = await _storage.spendGracias(kTemaSessionGraciasCost);
    if (!spent || !mounted) return;
    AnalyticsService().graciasSpent('tema_${tema.id}');
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => HablarPage(tema: tema)));
    if (!mounted) return;
    _load();
  }

  void _showInsufficientGraciasDialog(Tema tema) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Gracias insuficientes',
          style: AppTextStyles.serif(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        content: Text(
          'Necesitas $kTemaSessionGraciasCost gracias para hablar sobre "${tema.label}". '
          'Visita la pestaña Gracias para conseguir más.',
          style: AppTextStyles.sans(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Entendido',
              style: AppTextStyles.sans(
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openDiario() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const DiarioPage()));
  }

  void _openMural() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const MuralPage()));
  }

  Future<void> _openProfile() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const ProfilePage()));
    // Name, mood, or photo may have changed while on the profile screen.
    if (!mounted) return;
    _load();
  }

  void _openGracias() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const GraciasPage()));
  }

  void _openWidgetStore() {
    AnalyticsService().widgetStoreOpened();
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const WidgetStorePage()));
  }

  Future<void> _openDailyMission() async {
    final completed = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const DailyMissionPage()));
    if (completed != true || !mounted) return;
    _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _verse == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    final mood = _currentMood;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 40),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '$_greeting, $_userName',
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.sans(
                              fontSize: 12,
                              color: AppColors.mutedForeground,
                            ),
                          ),
                        ),
                        InkWell(
                          key: const Key('home_gracias_balance'),
                          onTap: _openGracias,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star,
                                size: 14,
                                color: AppColors.accent,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                '$_gracias',
                                style: AppTextStyles.sans(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.accent,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Text(
                                'GRACIAS',
                                style: AppTextStyles.sans(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.accent,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        MoodChip(currentMood: mood, onTap: _openMoodSheet),
                        InkWell(
                          onTap: _openProfile,
                          borderRadius: BorderRadius.circular(999),
                          child: CircleAvatar(
                            key: const Key('home_profile_avatar'),
                            radius: 18,
                            backgroundColor: AppColors.primary,
                            backgroundImage: _profileImagePath != null
                                ? FileImage(File(_profileImagePath!))
                                : null,
                            child: _profileImagePath == null
                                ? Text(
                                    _initials,
                                    style: AppTextStyles.sans(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  )
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: ConversationCard(
                      onSend: (text) => _openHablar(text.isEmpty ? null : text),
                    ),
                  ),
                  if (_recentEntries.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: RecentConversationsCard(
                        entries: _recentEntries,
                        onSeeAll: _openDiario,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: VerseOfDayCard(
                      verse: _verse!,
                      initiallyRevealed: _verseRevealed,
                      moodEmoji: mood?.emoji,
                      moodLabel: mood?.label,
                      onRevealed: () {
                        _storage.markVerseRevealedToday();
                        AnalyticsService().verseRevealed();
                      },
                      onInterpret: _interpretVerse,
                      onShare: _shareVerse,
                      onWidget: _openWidgetStore,
                      onReadChapter: () =>
                          _snack('Leer capítulo completo — próximamente'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: WidgetsCtaCard(onTap: _openWidgetStore),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: _MoodVersesBanner(
                      subtitle:
                          mood != null &&
                              kMoodToSubtitle.containsKey(mood.label)
                          ? kMoodToSubtitle[mood.label]!
                          : 'Palabras de paz y consuelo para ti',
                      onTap: () => _openMoodVerses(mood?.label),
                    ),
                  ),
                  const SizedBox(height: 32),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: StreakCalendar(
                      streak: _streak,
                      todayCompleted: _dailyMissionCompletedToday,
                      onDiscover: _openDailyMission,
                    ),
                  ),
                  const SizedBox(height: 32),
                  TemasCarousel(onTap: _openTemaSession),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: MuralCtaCard(onTap: _openMural),
                  ),
                ],
              ),
            ),
            const AdBannerWidget(),
          ],
        ),
      ),
    );
  }
}

class _MoodVersesBanner extends StatelessWidget {
  final String subtitle;
  final VoidCallback onTap;

  const _MoodVersesBanner({required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primary, AppColors.primaryLight],
          ),
        ),
        child: Stack(
          children: [
            const Positioned(
              right: 0,
              top: 0,
              child: Icon(
                Icons.auto_awesome,
                color: AppColors.accent,
                size: 16,
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 24),
                  child: Text(
                    'Versículos especiales para ti',
                    style: AppTextStyles.serif(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTextStyles.sans(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'Ver ahora →',
                    style: AppTextStyles.sans(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.accent,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown once per new streak day (see `_HomePageState._showStreakCelebration`)
/// — a small, self-contained congratulations card, not tied to
/// [StreakCalendar]'s persistent on-page display.
class _StreakCelebrationDialog extends StatelessWidget {
  final int streak;
  final VoidCallback onClose;

  const _StreakCelebrationDialog({required this.streak, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppColors.badgeBg, shape: BoxShape.circle),
            child: const Icon(Icons.local_fire_department, size: 40, color: AppColors.accent),
          ),
          const SizedBox(height: 16),
          Text(
            '¡$streak ${streak == 1 ? 'día' : 'días'} seguidos!',
            style: AppTextStyles.serif(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'Tu constancia es un regalo. Sigue así.',
            textAlign: TextAlign.center,
            style: AppTextStyles.sans(fontSize: 13, color: AppColors.mutedForeground),
          ),
        ],
      ),
      actions: [
        SizedBox(
          width: double.infinity,
          height: 44,
          child: ElevatedButton(
            key: const Key('streak_celebration_close_button'),
            onPressed: onClose,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            child: Text('Seguir', style: AppTextStyles.sans(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
          ),
        ),
      ],
    );
  }
}
