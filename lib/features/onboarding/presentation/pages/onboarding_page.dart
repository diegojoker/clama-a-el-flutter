import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/verse.dart';
import '../../../../data/repositories/verse_repository.dart';
import '../../../../data/services/analytics_service.dart';
import '../../../../data/services/app_storage_service.dart';
import '../../../../data/services/notification_service.dart';
import '../../../shell/presentation/pages/root_shell.dart';
import '../../../widget_store/presentation/pages/widget_store_page.dart';
import '../widgets/onboarding_progress_dots.dart';
import '../widgets/step_gift.dart';
import '../widgets/step_gracias.dart';
import '../widgets/step_mood.dart';
import '../widgets/step_name.dart';
import '../widgets/step_tradition.dart';
import '../widgets/step_welcome.dart';
import '../widgets/step_widget_preview.dart';

const kOnboardingTotalSteps = 7;

/// 7-step first-run onboarding, ported from `routes/onboarding.tsx`. Only
/// shown once — [AppGate] gates on `vdd:onboarded`.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _storage = AppStorageService();
  final _verseRepository = VerseRepository();
  final _notifications = NotificationService();
  int _step = 0;
  String _name = '';
  String? _mood;
  String? _tradition;

  void _goTo(int step) => setState(() => _step = step);

  /// Verse shown in the step-6 widget preview — matches the mood chosen in
  /// step 3, falling back to the verse of the day if no mood was picked.
  Future<Verse> _widgetPreviewVerse() => _verseRepository.getVerseForMood(_mood);

  /// Persists everything collected so far and marks onboarding done.
  /// Returns the gracias balance to show/animate.
  Future<int> _persistAndComplete() async {
    if (_name.trim().isNotEmpty) await _storage.setUserName(_name.trim());
    if (_mood != null) await _storage.setCurrentMood(_mood!);
    if (_tradition != null) await _storage.setTradition(_tradition!);
    await _storage.setOnboarded(true);

    // Notifications default to on — schedule the daily reminder for 8am on
    // this very first open instead of waiting for the user to visit Ajustes.
    await _storage.setNotificationEnabled(true);
    await _notifications.scheduleDaily(const TimeOfDay(hour: 8, minute: 0), mood: _mood);
    await _storage.setMuralNotificationsEnabled(true);

    // Not awaited — analytics is best-effort and must never delay finishing
    // onboarding (AnalyticsService still guards/times out internally so
    // this can't leak an unhandled rejection).
    if (_name.trim().isNotEmpty) AnalyticsService().identify(_name.trim());
    AnalyticsService().onboardingCompleted(mood: _mood, tradition: _tradition);

    // Seeds to kInitialGraciasBalance (30) on first read — this *is* the
    // welcome gift, so the Gift step doesn't separately credit on top of it.
    return _storage.getGraciasBalance();
  }

  Future<void> _finish() async {
    await _persistAndComplete();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const RootShell()),
    );
  }

  /// Previews the widget store *without* completing onboarding — pushed on
  /// the onboarding page's own stack (not a replacement) so the back button
  /// returns here, still on step 6, letting the user finish normally via
  /// "Comenzar mi camino".
  Future<void> _finishViaWidgets() async {
    AnalyticsService().widgetStoreOpened();
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const WidgetStorePage()),
    );
  }

  static const _kBackgroundImageUrl = 'https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05?w=800';

  @override
  Widget build(BuildContext context) {
    final isGiftStep = _step == 6;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // A soft pastel landscape wash behind every step except the Gift
          // step (which keeps its own warm gradient) — tinted heavily with
          // the theme background so foreground text stays fully legible.
          if (!isGiftStep) ...[
            Positioned.fill(
              child: Image.network(
                _kBackgroundImageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
              ),
            ),
            Positioned.fill(
              child: Container(color: AppColors.background.withValues(alpha: 0.88)),
            ),
          ],
          SafeArea(
            child: Container(
              decoration: isGiftStep
                  ? const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFFFAF7F2), Color(0xFFFEF3C7)],
                      ),
                    )
                  : null,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                child: Column(
                  children: [
                    OnboardingProgressDots(step: _step, totalSteps: kOnboardingTotalSteps),
                    const SizedBox(height: 24),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: KeyedSubtree(
                          key: ValueKey(_step),
                          child: _buildStep(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 0:
        return StepWelcome(onNext: () => _goTo(1));
      case 1:
        return StepName(
          name: _name,
          onChanged: (v) => setState(() => _name = v),
          onNext: () => _goTo(2),
        );
      case 2:
        return StepMood(
          name: _name,
          mood: _mood,
          onSelect: (v) => setState(() => _mood = v),
          onNext: () => _goTo(3),
        );
      case 3:
        return StepTradition(
          tradition: _tradition,
          onSelect: (v) => setState(() => _tradition = v),
          onNext: () => _goTo(4),
        );
      case 4:
        return StepGracias(onNext: () => _goTo(5));
      case 5:
        return FutureBuilder<Verse>(
          future: _widgetPreviewVerse(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator(color: AppColors.primary));
            }
            return StepWidgetPreview(
              verse: snapshot.data!,
              onSkip: () => _goTo(6),
              onGoWidgets: _finishViaWidgets,
            );
          },
        );
      case 6:
        return FutureBuilder<int>(
          future: _storage.getGraciasBalance(),
          builder: (context, snapshot) {
            return StepGift(
              name: _name,
              graciasBalance: snapshot.data ?? AppStorageService.kInitialGraciasBalance,
              onFinish: _finish,
            );
          },
        );
      default:
        return const SizedBox.shrink();
    }
  }
}
