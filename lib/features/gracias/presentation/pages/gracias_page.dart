import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../data/services/ad_service.dart';
import '../../../../data/services/analytics_service.dart';
import '../../../../data/services/app_storage_service.dart';

class _EarnAction {
  final String id;
  final IconData icon;
  final String title;
  final int reward;

  const _EarnAction({required this.id, required this.icon, required this.title, required this.reward});
}

const _kEarnActions = [
  _EarnAction(id: 'video', icon: Icons.play_circle_outline, title: 'Ver un video corto', reward: 3),
  _EarnAction(id: 'share_app', icon: Icons.share_outlined, title: 'Compartir la app', reward: 5),
  _EarnAction(id: 'follow_instagram', icon: Icons.camera_alt_outlined, title: 'Seguir en Instagram', reward: 2),
  _EarnAction(id: 'rate_app', icon: Icons.favorite_outline, title: 'Calificar la app', reward: 10),
];

class _PricePackage {
  final int amount;
  final String price;
  final String description;
  final bool popular;

  const _PricePackage({
    required this.amount,
    required this.price,
    required this.description,
    this.popular = false,
  });
}

const _kPricePackages = [
  _PricePackage(amount: 30, price: r'$0.99', description: 'Ideal para empezar'),
  _PricePackage(amount: 100, price: r'$2.99', description: 'El más elegido', popular: true),
  _PricePackage(amount: 300, price: r'$6.99', description: 'Ahorro máximo'),
];

/// "Gracias" tab: free one-time earn actions + purchase packages, ported
/// from `routes/gracias.tsx`.
///
/// The reference grants gracias on every tap, with no limit, and purchase
/// cards silently add currency too — fine for a Lovable demo, but here each
/// free action pays out once (tracked in `vdd:gracias_claimed_actions`) and
/// purchases show a "coming soon" dialog instead of minting free currency,
/// since there's no real payment backend wired up yet.
class GraciasPage extends StatefulWidget {
  const GraciasPage({super.key});

  @override
  State<GraciasPage> createState() => _GraciasPageState();
}

class _GraciasPageState extends State<GraciasPage> {
  final _storage = AppStorageService();
  final _adService = AdService();
  bool _loading = true;
  int _balance = 0;
  Set<String> _claimed = {};
  bool _watchingRewardedAd = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final balance = await _storage.getGraciasBalance();
    final claimed = await _storage.getClaimedGraciasActions();
    if (!mounted) return;
    setState(() {
      _balance = balance;
      _claimed = claimed;
      _loading = false;
    });
  }

  Future<void> _handleClaim(_EarnAction action) async {
    final ok = await _storage.claimGraciasAction(action.id, action.reward);
    if (!ok || !mounted) return;
    AnalyticsService().graciasEarned(action.id);
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('¡Has ganado ${action.reward} gracias!')));
  }

  /// Unlike [_handleClaim]'s one-time actions, this is repeatable — no
  /// `claimGraciasAction`/`_claimed` tracking. Deliberately available even
  /// to subscribers (unlike every other rewarded-ad offer this app has) —
  /// it's a purely optional bonus, not a scarcity workaround, so there's no
  /// `isSubscriber()` check here; see `AdService`'s doc comment. Gracias are
  /// only credited if [AdService.showRewardedAd] returns `true` (the SDK's
  /// "user earned reward" callback actually fired) — closing early earns
  /// nothing.
  Future<void> _handleWatchRewardedAd() async {
    if (_watchingRewardedAd) return;
    setState(() => _watchingRewardedAd = true);
    final earned = await _adService.showRewardedAd();
    if (!mounted) return;
    setState(() => _watchingRewardedAd = false);
    if (!earned) return;
    await _storage.earnGracias(kRewardedAdGracias);
    AnalyticsService().graciasEarned('rewarded_ad');
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('¡Has ganado $kRewardedAdGracias gracias!')));
  }

  void _handlePurchaseTap(_PricePackage package) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: Text('Próximamente', style: AppTextStyles.serif(fontSize: 18, fontWeight: FontWeight.w600)),
        content: Text(
          'Las compras dentro de la app estarán disponibles próximamente.',
          style: AppTextStyles.sans(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Entendido', style: AppTextStyles.sans(fontWeight: FontWeight.w600, color: AppColors.primary)),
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
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : ListView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Gracias', style: AppTextStyles.serif(fontSize: 28, fontWeight: FontWeight.w700)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star, size: 16, color: AppColors.accent),
                            const SizedBox(width: 6),
                            Text(
                              '$_balance',
                              key: const Key('gracias_balance_display'),
                              style: AppTextStyles.sans(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.accent),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'GANAR GRATIS',
                    style: AppTextStyles.sans(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.mutedForeground,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _RewardedAdCard(loading: _watchingRewardedAd, onTap: _handleWatchRewardedAd),
                  const SizedBox(height: 10),
                  for (final action in _kEarnActions) ...[
                    _ActionCard(
                      action: action,
                      claimed: _claimed.contains(action.id),
                      onTap: () => _handleClaim(action),
                    ),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 20),
                  Text(
                    'COMPRAR',
                    style: AppTextStyles.sans(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.mutedForeground,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final package in _kPricePackages) ...[
                    _PriceCard(package: package, onTap: () => _handlePurchaseTap(package)),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 12),
                  Text(
                    'Las compras ayudan a mantener la app y llevar la Palabra de Dios a más personas. Gracias por tu apoyo.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.sans(fontSize: 11, color: AppColors.mutedForeground, height: 1.4),
                  ),
                ],
              ),
      ),
    );
  }
}

/// The one repeatable earn action on this page — everything else in
/// [_kEarnActions] pays out once and disables itself forever, but a
/// rewarded ad can be watched again any time one is available.
class _RewardedAdCard extends StatelessWidget {
  final bool loading;
  final VoidCallback onTap;

  const _RewardedAdCard({required this.loading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.smart_display_outlined, size: 20, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Ver anuncio y ganar gracias',
              style: AppTextStyles.sans(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
          SizedBox(
            height: 44,
            child: ElevatedButton(
              key: const Key('gracias_rewarded_ad_button'),
              onPressed: loading ? null : onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.5),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: loading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star, size: 14, color: Colors.white),
                        const SizedBox(width: 4),
                        Text(
                          '+$kRewardedAdGracias',
                          style: AppTextStyles.sans(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final _EarnAction action;
  final bool claimed;
  final VoidCallback onTap;

  const _ActionCard({required this.action, required this.claimed, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(action.icon, size: 20, color: claimed ? AppColors.mutedForeground : AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              action.title,
              style: AppTextStyles.sans(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
          SizedBox(
            height: 44,
            child: ElevatedButton(
              onPressed: claimed ? null : onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.background,
                disabledForegroundColor: AppColors.mutedForeground,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: claimed
                  ? Text('Listo ✓', style: AppTextStyles.sans(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.mutedForeground))
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star, size: 14, color: Colors.white),
                        const SizedBox(width: 4),
                        Text(
                          '+${action.reward}',
                          style: AppTextStyles.sans(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PriceCard extends StatelessWidget {
  final _PricePackage package;
  final VoidCallback onTap;

  const _PriceCard({required this.package, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: package.popular ? AppColors.accent : AppColors.border, width: package.popular ? 1.5 : 1),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (package.popular)
            Positioned(
              top: -22,
              left: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(999)),
                child: Text(
                  'MÁS POPULAR',
                  style: AppTextStyles.sans(fontSize: 9, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: 0.5),
                ),
              ),
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('${package.amount}', style: AppTextStyles.sans(fontSize: 22, fontWeight: FontWeight.w700)),
                      const SizedBox(width: 6),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          'GRACIAS',
                          style: AppTextStyles.sans(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.mutedForeground,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(package.description, style: AppTextStyles.sans(fontSize: 12, color: AppColors.mutedForeground)),
                ],
              ),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: onTap,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: Text(
                    package.price,
                    style: AppTextStyles.sans(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
