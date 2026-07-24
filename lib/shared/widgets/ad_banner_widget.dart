import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../../data/services/ad_config.dart';
import '../../data/services/app_storage_service.dart';

/// Standard mobile banner size (320x50) — used both for the actual
/// [BannerAd] and to reserve a fixed footer height up front, so the ad
/// loading in doesn't shift any layout around it.
const kAdBannerHeight = 50.0;

/// Retention grace period — no banners at all for the first 3 days after
/// install, regardless of subscriber status, so a brand-new user's first
/// impression of the app is ad-free. See [AppStorageService.getFirstInstallDate].
const kBannerDelayDays = 3;

/// Fixed-footer banner ad for Home and Mural. Reserves [kAdBannerHeight] of
/// space as soon as the eligibility check resolves (not just once the ad
/// itself finishes loading), so nothing above it ever jumps — the space
/// just sits blank until the ad is ready. Renders nothing at all for
/// subscribers, or during the first [kBannerDelayDays] days after install.
class AdBannerWidget extends StatefulWidget {
  const AdBannerWidget({super.key});

  @override
  State<AdBannerWidget> createState() => _AdBannerWidgetState();
}

class _AdBannerWidgetState extends State<AdBannerWidget> {
  final _storage = AppStorageService();
  BannerAd? _bannerAd;
  bool _loaded = false;
  bool _eligible = false;
  bool _checkingEligibility = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final results = await Future.wait([_storage.isSubscriber(), _storage.getFirstInstallDate()]);
    if (!mounted) return;
    final isSubscriber = results[0] as bool;
    final firstInstallDate = results[1] as DateTime;
    final daysSinceInstall = DateTime.now().difference(firstInstallDate).inDays;
    final eligible = !isSubscriber && daysSinceInstall >= kBannerDelayDays;
    setState(() {
      _eligible = eligible;
      _checkingEligibility = false;
    });
    if (eligible) _loadAd();
  }

  void _loadAd() {
    final ad = BannerAd(
      adUnitId: AdConfig.bannerUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
        },
      ),
    );
    _bannerAd = ad;
    // BannerAd.load() itself rejecting (rather than the normal path of
    // resolving and reporting success/failure async via the listener above)
    // is unusual in a real app, but does happen when the platform channel
    // has no handler at all — e.g. under `flutter test`, which never runs
    // through `main()`'s `MobileAds.instance.initialize()`. Left unguarded,
    // that becomes an unhandled Future rejection; caught here, it just
    // means the reserved footer space stays blank, same as any other
    // failed-to-load outcome.
    ad.load().catchError((Object error) {
      developer.log('BannerAd.load() rejected', name: 'AdBannerWidget', error: error);
    });
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showing = !_checkingEligibility && _eligible;
    final ad = _bannerAd;
    return SizedBox(
      key: const Key('ad_banner_widget_box'),
      height: showing ? kAdBannerHeight : 0,
      width: double.infinity,
      child: showing && _loaded && ad != null ? Center(child: AdWidget(ad: ad)) : const SizedBox.shrink(),
    );
  }
}
