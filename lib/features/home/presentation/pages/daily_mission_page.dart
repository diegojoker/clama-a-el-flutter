import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/constants/daily_missions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../data/services/ad_service.dart';
import '../../../../data/services/app_storage_service.dart';

const _kDailyMissionReward = 5;
const _kBonusMissionReward = 3;

/// "Descubrir" → "Momento con Dios": a reflection question keyed to today's
/// weekday, a free-text answer (not persisted — this is a private moment of
/// reflection, not a diary entry), and on completion a +5 gracias reward
/// plus a short celebration before returning to Home. Pops `true` when the
/// mission was actually completed so [HomePage] knows to reload.
///
/// Two rewarded-ad extras, both hidden entirely for subscribers (they're
/// scarcity/bonus workarounds, not the Gracias tab's "opt in any time" one):
/// right after completing, an offer to double the reward; and — once
/// today's main mission is already done (this visit or an earlier one) — an
/// optional bonus reflection unlockable by watching another ad.
class DailyMissionPage extends StatefulWidget {
  const DailyMissionPage({super.key});

  @override
  State<DailyMissionPage> createState() => _DailyMissionPageState();
}

class _DailyMissionPageState extends State<DailyMissionPage> with SingleTickerProviderStateMixin {
  final _storage = AppStorageService();
  final _adService = AdService();
  final _controller = TextEditingController();
  final _bonusController = TextEditingController();
  late final AnimationController _celebrationController;

  bool _loading = true;
  bool _alreadyCompletedToday = false;
  bool _celebrating = false;
  bool _isSubscriber = false;

  bool _showDoubleOffer = false;
  bool _watchingDoubleAd = false;
  bool _doubled = false;

  bool _bonusCompletedToday = false;
  bool _bonusUnlocked = false;
  bool _watchingBonusAd = false;

  @override
  void initState() {
    super.initState();
    _celebrationController = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _load();
  }

  Future<void> _load() async {
    final results = await Future.wait([
      _storage.isDailyMissionCompletedToday(),
      _storage.isDailyMissionBonusCompletedToday(),
      _storage.isSubscriber(),
    ]);
    if (!mounted) return;
    setState(() {
      _alreadyCompletedToday = results[0];
      _bonusCompletedToday = results[1];
      _isSubscriber = results[2];
      _loading = false;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _bonusController.dispose();
    _celebrationController.dispose();
    super.dispose();
  }

  bool get _canComplete => !_celebrating && !_alreadyCompletedToday && _controller.text.trim().isNotEmpty;

  Future<void> _complete() async {
    if (!_canComplete) return;
    final credited = await _storage.completeDailyMission(reward: _kDailyMissionReward);
    if (!mounted || !credited) return;
    setState(() => _celebrating = true);
    await _celebrationController.forward(from: 0);
    await Future.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;
    setState(() => _showDoubleOffer = true);
  }

  Future<void> _handleDoubleReward() async {
    if (_watchingDoubleAd || _doubled || _isSubscriber) return;
    setState(() => _watchingDoubleAd = true);
    final earned = await _adService.showRewardedAd();
    if (!mounted) return;
    setState(() => _watchingDoubleAd = false);
    if (!earned) return;
    final doubled = await _storage.doubleDailyMissionReward(reward: _kDailyMissionReward);
    if (!mounted || !doubled) return;
    setState(() => _doubled = true);
  }

  /// Interstitial trigger point: finishing the daily mission flow (whether
  /// or not the reward was doubled) — one of this app's transition points,
  /// gated the same as every other by `AdService`'s own cooldown/session
  /// cap/consecutive-transition rules.
  void _finish() {
    unawaited(_adService.maybeShowInterstitial());
    Navigator.of(context).pop(true);
  }

  Future<void> _handleUnlockBonus() async {
    if (_watchingBonusAd || _bonusUnlocked || _bonusCompletedToday || _isSubscriber) return;
    setState(() => _watchingBonusAd = true);
    final earned = await _adService.showRewardedAd();
    if (!mounted) return;
    setState(() {
      _watchingBonusAd = false;
      if (earned) _bonusUnlocked = true;
    });
  }

  bool get _canCompleteBonus => _bonusUnlocked && !_bonusCompletedToday && _bonusController.text.trim().isNotEmpty;

  Future<void> _completeBonus() async {
    if (!_canCompleteBonus) return;
    final credited = await _storage.completeDailyMissionBonus(reward: _kBonusMissionReward);
    if (!mounted || !credited) return;
    setState(() => _bonusCompletedToday = true);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('¡Has ganado $_kBonusMissionReward gracias extra!')));
  }

  @override
  Widget build(BuildContext context) {
    final question = dailyMissionQuestionFor(DateTime.now());
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 20, 4),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: Icon(Icons.arrow_back, color: AppColors.foreground),
                  ),
                  Text('Momento con Dios', style: AppTextStyles.serif(fontSize: 18, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : _celebrating
                      ? _CelebrationView(
                          animation: _celebrationController,
                          reward: _doubled ? _kDailyMissionReward * 2 : _kDailyMissionReward,
                          showDoubleOffer: _showDoubleOffer && !_isSubscriber && !_doubled,
                          watchingDoubleAd: _watchingDoubleAd,
                          doubled: _doubled,
                          onDouble: _handleDoubleReward,
                          onContinue: _showDoubleOffer ? _finish : null,
                        )
                      : _buildMission(question),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMission(String question) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: AppColors.badgeBg, borderRadius: BorderRadius.circular(999)),
            child: Text(
              '⭐ +$_kDailyMissionReward gracias al completar',
              style: AppTextStyles.sans(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.badgeText),
            ),
          ),
          const SizedBox(height: 20),
          Text(question, style: AppTextStyles.serif(fontSize: 22, fontWeight: FontWeight.w700, height: 1.3)),
          const SizedBox(height: 20),
          if (_alreadyCompletedToday) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: AppColors.accent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Ya viviste tu Momento con Dios de hoy. Vuelve mañana por una nueva pregunta.',
                      style: AppTextStyles.sans(fontSize: 14, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
            if (!_isSubscriber) ...[
              const SizedBox(height: 16),
              _buildBonusSection(),
            ],
          ] else ...[
            TextField(
              key: const Key('daily_mission_answer_field'),
              controller: _controller,
              minLines: 4,
              maxLines: 8,
              onChanged: (_) => setState(() {}),
              style: AppTextStyles.sans(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Escribe tu respuesta aquí...',
                hintStyle: AppTextStyles.sans(fontSize: 14, color: AppColors.mutedForeground),
                filled: true,
                fillColor: AppColors.card,
                contentPadding: const EdgeInsets.all(16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: AppColors.border),
                ),
                focusedBorder: const OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                  borderSide: BorderSide(color: AppColors.accent, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                key: const Key('daily_mission_complete_button'),
                onPressed: _canComplete ? _complete : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.4),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: Text(
                  'Completar momento',
                  style: AppTextStyles.sans(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBonusSection() {
    if (_bonusCompletedToday) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(Icons.check_circle, color: AppColors.accent),
            const SizedBox(width: 10),
            Expanded(
              child: Text('Misión bonus completada — nos vemos mañana.', style: AppTextStyles.sans(fontSize: 13, fontWeight: FontWeight.w500)),
            ),
          ],
        ),
      );
    }

    if (!_bonusUnlocked) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.accent.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            const Icon(Icons.smart_display_outlined, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Misión bonus: +$_kBonusMissionReward gracias extra',
                style: AppTextStyles.sans(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
            SizedBox(
              height: 40,
              child: ElevatedButton(
                key: const Key('daily_mission_bonus_unlock_button'),
                onPressed: _watchingBonusAd ? null : _handleUnlockBonus,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.5),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: _watchingBonusAd
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text('Ver anuncio', style: AppTextStyles.sans(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white)),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(bonusMissionQuestionFor(DateTime.now()), style: AppTextStyles.serif(fontSize: 16, fontWeight: FontWeight.w700, height: 1.3)),
          const SizedBox(height: 12),
          TextField(
            key: const Key('daily_mission_bonus_answer_field'),
            controller: _bonusController,
            minLines: 2,
            maxLines: 5,
            onChanged: (_) => setState(() {}),
            style: AppTextStyles.sans(fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Escribe tu respuesta aquí...',
              hintStyle: AppTextStyles.sans(fontSize: 14, color: AppColors.mutedForeground),
              filled: true,
              fillColor: AppColors.background,
              contentPadding: const EdgeInsets.all(14),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.border)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.border)),
              focusedBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(14)),
                borderSide: BorderSide(color: AppColors.accent, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              key: const Key('daily_mission_bonus_complete_button'),
              onPressed: _canCompleteBonus ? _completeBonus : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.4),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              child: Text('Completar misión bonus', style: AppTextStyles.sans(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}

class _CelebrationView extends StatelessWidget {
  final Animation<double> animation;
  final int reward;
  final bool showDoubleOffer;
  final bool watchingDoubleAd;
  final bool doubled;
  final VoidCallback onDouble;
  final VoidCallback? onContinue;

  const _CelebrationView({
    required this.animation,
    required this.reward,
    required this.showDoubleOffer,
    required this.watchingDoubleAd,
    required this.doubled,
    required this.onDouble,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          final t = animation.value;
          final checkScale = Curves.elasticOut.transform(t.clamp(0, 1).toDouble());
          final textOpacity = (t - 0.3).clamp(0.0, 0.7) / 0.7;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 140,
                height: 140,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    ..._particles(t),
                    Transform.scale(
                      scale: checkScale,
                      child: Container(
                        width: 88,
                        height: 88,
                        decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
                        child: const Icon(Icons.check, color: Colors.white, size: 44),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Opacity(
                opacity: textOpacity,
                child: Column(
                  children: [
                    Text(
                      '¡Momento completado!',
                      style: AppTextStyles.serif(fontSize: 22, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '+$reward gracias',
                      style: AppTextStyles.sans(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.accent),
                    ),
                    if (showDoubleOffer) ...[
                      const SizedBox(height: 24),
                      SizedBox(
                        width: 220,
                        height: 44,
                        child: ElevatedButton(
                          key: const Key('daily_mission_double_button'),
                          onPressed: watchingDoubleAd ? null : onDouble,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.5),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 0,
                          ),
                          child: watchingDoubleAd
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : Text('Duplicar viendo un anuncio', style: AppTextStyles.sans(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ] else if (doubled) ...[
                      const SizedBox(height: 12),
                      Text('¡Recompensa duplicada!', style: AppTextStyles.sans(fontSize: 12, color: AppColors.mutedForeground)),
                      const SizedBox(height: 12),
                    ] else
                      const SizedBox(height: 12),
                    if (onContinue != null)
                      TextButton(
                        key: const Key('daily_mission_finish_button'),
                        onPressed: onContinue,
                        child: Text('Continuar', style: AppTextStyles.sans(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.mutedForeground)),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _particles(double t) {
    const count = 10;
    final burst = Curves.easeOut.transform(t.clamp(0, 1).toDouble());
    final opacity = 1 - Curves.easeIn.transform(t.clamp(0, 1).toDouble());
    if (opacity <= 0) return const [];
    return List.generate(count, (i) {
      final angle = (i / count) * 2 * math.pi;
      final dist = 70 * burst;
      return Transform.translate(
        offset: Offset(math.cos(angle) * dist, math.sin(angle) * dist),
        child: Opacity(
          opacity: opacity,
          child: Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(color: AppColors.accentGlow, shape: BoxShape.circle),
          ),
        ),
      );
    });
  }
}
