import 'dart:async';

import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../data/models/verse.dart';
import '../../../../data/services/ad_service.dart';
import '../../../../data/services/app_storage_service.dart';
import '../../../../data/services/home_widget_service.dart';
import '../../../gracias/presentation/pages/gracias_page.dart';
import '../../models/widget_theme.dart';
import '../widgets/phone_mockup.dart';

/// Below this many missing gracias, the insufficient-gracias dialog offers
/// watching an ad to close the gap instead of just pointing at the Gracias
/// tab — see `_WidgetPreviewPageState._showInsufficientGraciasDialog`.
const kWidgetNearMissGraciasThreshold = 5;

/// How long a rewarded-ad "desbloquear por 24h" grants access to a theme
/// for — see `AppStorageService.setTempWidgetUnlock` and
/// `ClamaWidgetRenderer.kt`'s matching native-side expiry check.
const kTempWidgetUnlockDuration = Duration(hours: 24);

/// Fullscreen preview opened by tapping any theme card in [WidgetStorePage]:
/// a phone mockup showing the theme applied to a medium (2x2) widget with
/// the current verse, followed by the unlock/apply action. Pops `true` when
/// the theme was actually applied, so the caller knows to reload.
class WidgetPreviewPage extends StatefulWidget {
  final WidgetTheme theme;
  final Verse verse;

  const WidgetPreviewPage({super.key, required this.theme, required this.verse});

  @override
  State<WidgetPreviewPage> createState() => _WidgetPreviewPageState();
}

class _WidgetPreviewPageState extends State<WidgetPreviewPage> {
  final _storage = AppStorageService();
  final _homeWidgetService = HomeWidgetService();
  final _adService = AdService();

  bool _loading = true;
  bool _unlocked = false;
  int _gracias = 0;
  bool _applying = false;
  bool _isSubscriber = false;
  bool _watchingTempUnlockAd = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final results = await Future.wait([
      _storage.isThemeUnlocked(widget.theme.id),
      _storage.getGraciasBalance(),
      _storage.isSubscriber(),
    ]);
    if (!mounted) return;
    setState(() {
      _unlocked = results[0] as bool;
      _gracias = results[1] as int;
      _isSubscriber = results[2] as bool;
      _loading = false;
    });
  }

  Future<void> _applyTheme() async {
    setState(() => _applying = true);
    try {
      await _storage.setWidgetTheme(widget.theme.id);
      final tempExpiry = await _storage.getTempUnlockExpiry(widget.theme.id);
      await _homeWidgetService.syncAll(
        verse: widget.verse,
        themeId: widget.theme.id,
        tempUnlockExpiresAt: tempExpiry,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _applying = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('No se pudo aplicar el tema. Inténtalo de nuevo.')));
    }
  }

  /// Rewarded-ad trigger point: unlock this theme for [kTempWidgetUnlockDuration]
  /// instead of buying it outright — an alternative to the gracias purchase,
  /// available whenever the theme isn't already unlocked (any amount of
  /// gracias, not just a near-miss). Hidden entirely for subscribers, same
  /// as every other scarcity-driven rewarded offer. The native widget
  /// itself (not just this screen) enforces the expiry — see
  /// `ClamaWidgetRenderer.kt`.
  Future<void> _handleWatchAdForTempUnlock() async {
    if (_watchingTempUnlockAd || _isSubscriber) return;
    setState(() => _watchingTempUnlockAd = true);
    final earned = await _adService.showRewardedAd();
    if (!mounted) return;
    setState(() => _watchingTempUnlockAd = false);
    if (!earned) return;
    final expiresAt = DateTime.now().add(kTempWidgetUnlockDuration);
    await _storage.setTempWidgetUnlock(widget.theme.id, expiresAt);
    if (!mounted) return;
    setState(() => _unlocked = true);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('¡Desbloqueado por 24 horas! Ya puedes aplicarlo.')));
  }

  Future<void> _handlePrimaryAction() async {
    if (_unlocked) {
      await _applyTheme();
      return;
    }
    // Verify balance first — this whole flow runs as one strict sequence
    // (verify → debit → unlock → select → sync) with no step kicked off in
    // parallel, so a failure partway can't leave gracias debited without
    // the theme actually being unlocked.
    if (_gracias < widget.theme.cost) {
      unawaited(_showInsufficientGraciasDialog());
      return;
    }

    setState(() => _applying = true);
    final spent = await _storage.spendGracias(widget.theme.cost);
    if (!spent) {
      if (!mounted) return;
      setState(() => _applying = false);
      return;
    }

    try {
      await _storage.unlockTheme(widget.theme.id);
      await _storage.setWidgetTheme(widget.theme.id);
      await _homeWidgetService.syncAll(verse: widget.verse, themeId: widget.theme.id);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      // Roll back the debit — the user shouldn't lose gracias for a theme
      // that never actually finished unlocking.
      await _storage.earnGracias(widget.theme.cost);
      if (!mounted) return;
      setState(() => _applying = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('No se pudo aplicar el tema. Tus gracias fueron devueltas.')));
    }
  }

  /// Sales pitch, not a dead end: "Ver cómo ganar gracias →" routes straight
  /// to [GraciasPage] instead of just informing the user they're short. When
  /// the gap is small (< [kWidgetNearMissGraciasThreshold]) and the user
  /// isn't a subscriber, also offers watching a rewarded ad to help close
  /// it — a second rewarded-ad trigger point alongside the always-available
  /// "unlock for 24h" option on the main screen.
  Future<void> _showInsufficientGraciasDialog() async {
    final missing = widget.theme.cost - _gracias;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => _WidgetInsufficientGraciasDialog(
        missing: missing,
        showWatchAd: missing < kWidgetNearMissGraciasThreshold && !_isSubscriber,
        adService: _adService,
        onGraciasEarned: () async {
          final balance = await _storage.getGraciasBalance();
          if (!mounted) return;
          setState(() => _gracias = balance);
        },
        onBuyGracias: () {
          Navigator.of(dialogContext).pop();
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GraciasPage()));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 4, 20, 4),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: Icon(Icons.arrow_back, color: AppColors.foreground),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: PhoneMockup(theme: widget.theme, verse: widget.verse),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                    child: Column(
                      children: [
                        Text(widget.theme.name, style: AppTextStyles.serif(fontSize: 20, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(
                          widget.theme.costLabel,
                          style: AppTextStyles.sans(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.accent),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
                    child: SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        key: const Key('widget_preview_primary_button'),
                        onPressed: _applying ? null : _handlePrimaryAction,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.6),
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: _applying
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : Text(
                                _unlocked ? 'Aplicar este tema' : 'Desbloquear — ${widget.theme.costLabel}',
                                style: AppTextStyles.sans(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
                              ),
                      ),
                    ),
                  ),
                  if (!_unlocked && !_isSubscriber)
                    TextButton.icon(
                      key: const Key('widget_preview_temp_unlock_button'),
                      onPressed: _watchingTempUnlockAd || _applying ? null : _handleWatchAdForTempUnlock,
                      icon: _watchingTempUnlockAd
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                            )
                          : const Icon(Icons.smart_display_outlined, size: 16, color: AppColors.primary),
                      label: Text(
                        'Ver anuncio y desbloquear por 24h',
                        style: AppTextStyles.sans(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text('← Volver', style: AppTextStyles.sans(fontSize: 13, color: AppColors.mutedForeground)),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _WidgetInsufficientGraciasDialog extends StatefulWidget {
  final int missing;
  final bool showWatchAd;
  final AdService adService;
  final Future<void> Function() onGraciasEarned;
  final VoidCallback onBuyGracias;

  const _WidgetInsufficientGraciasDialog({
    required this.missing,
    required this.showWatchAd,
    required this.adService,
    required this.onGraciasEarned,
    required this.onBuyGracias,
  });

  @override
  State<_WidgetInsufficientGraciasDialog> createState() => _WidgetInsufficientGraciasDialogState();
}

class _WidgetInsufficientGraciasDialogState extends State<_WidgetInsufficientGraciasDialog> {
  bool _watchingAd = false;
  bool _earned = false;

  Future<void> _handleWatchAd() async {
    if (_watchingAd) return;
    setState(() => _watchingAd = true);
    final earned = await widget.adService.showRewardedAd();
    if (!mounted) return;
    setState(() => _watchingAd = false);
    if (!earned) return;
    await AppStorageService().earnGracias(kRewardedAdGracias);
    await widget.onGraciasEarned();
    if (!mounted) return;
    setState(() => _earned = true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      // Up to 3 stacked action buttons now (ad, buy, cancel) — scrollable
      // so a short screen or larger accessibility text size never overflows
      // instead of just clipping/erroring.
      scrollable: true,
      title: Text('Necesitas más gracias ✨', style: AppTextStyles.serif(fontSize: 18, fontWeight: FontWeight.w600)),
      content: Text(
        _earned
            ? '¡Ganaste $kRewardedAdGracias gracias! Ya puedes intentar desbloquear de nuevo.'
            : 'Te faltan ${widget.missing} gracias para desbloquear este tema. ¡Consíguelas ahora!',
        style: AppTextStyles.sans(fontSize: 14),
      ),
      actions: _earned
          ? [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text('Entendido', style: AppTextStyles.sans(fontWeight: FontWeight.w600, color: AppColors.primary)),
              ),
            ]
          : [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.showWatchAd) ...[
                    SizedBox(
                      height: 46,
                      child: ElevatedButton(
                        key: const Key('widget_preview_watch_ad_button'),
                        onPressed: _watchingAd ? null : _handleWatchAd,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: _watchingAd
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : Text(
                                'Ver anuncio para completar (+$kRewardedAdGracias gracias)',
                                style: AppTextStyles.sans(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white),
                              ),
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],
                  SizedBox(
                    height: 46,
                    child: ElevatedButton(
                      onPressed: widget.onBuyGracias,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(
                        'Ver cómo ganar gracias →',
                        style: AppTextStyles.sans(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text('Quizás después', style: AppTextStyles.sans(fontSize: 13, color: AppColors.mutedForeground)),
                  ),
                ],
              ),
            ],
    );
  }
}
