import 'dart:async';
import 'dart:developer' as developer;
import 'dart:math';

import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';
import 'app_storage_service.dart';

/// Minimum time between two interstitials — randomized 8-10 minutes each
/// time one is shown, rather than a single fixed value, so the gap isn't
/// perfectly predictable. See [AdService.maybeShowInterstitial].
const _kInterstitialCooldownMinMinutes = 8;
const _kInterstitialCooldownMaxMinutes = 10;

/// Hard ceiling on interstitials per app session (process lifetime) — not
/// persisted, resets naturally on a fresh app start. On top of the cooldown
/// above, this caps total exposure even across a very long single session.
const kMaxInterstitialsPerSession = 3;

/// Gracias credited for the Gracias tab's "Ver anuncio y ganar gracias"
/// card — see `showRewardedAd`. Deliberately distinct from every existing
/// `_EarnAction` reward there (video=3, share_app=5, follow_instagram=2,
/// rate_app=10) since this one is repeatable where those are one-time.
const kRewardedAdGracias = 4;

/// App Open ad eligibility window — see [AdService.maybeShowAppOpenAd].
const kAppOpenAdMinHoursSinceLastOpen = 4;

/// Centralizes every AdMob interaction: interstitial preloading + frequency
/// limiting (cooldown, per-session cap, never two transitions in a row —
/// see [maybeShowInterstitial]) and the generic rewarded-ad show flow.
/// Banner ads are simpler (load-and-display, no shared state) and are
/// handled directly by `AdBannerWidget` instead.
///
/// Subscriber gating is deliberately asymmetric and lives at different
/// layers: interstitials are *always* gated here (mandatory ad surfaces
/// disappear entirely for subscribers), but [showRewardedAd] itself is
/// **not** gated — the Gracias tab's "watch an ad, earn gracias" card is
/// meant to stay available even to subscribers who want to use it by
/// choice, while every *other* (contextual/scarcity-driven) rewarded offer
/// this app adds is expected to check `AppStorageService.isSubscriber()`
/// itself before ever showing its own button, so it disappears completely
/// for subscribers without this shared method needing two behaviors.
///
/// The interstitial's preloaded instance and session counters are held in
/// static state — unlike the rest of this app's "stateless wrapper over
/// SharedPreferences" services, an actually-loaded [InterstitialAd] is a
/// real in-memory object (and "how many shown this session" is inherently
/// process-lifetime state) that must survive across the many places
/// `AdService()` gets instantiated fresh (matching this codebase's usual
/// `final _x = SomeService();` per-widget pattern).
class AdService {
  static InterstitialAd? _preloadedInterstitial;
  static bool _isPreloadingInterstitial = false;
  static int _interstitialsShownThisSession = 0;

  static AppOpenAd? _preloadedAppOpenAd;
  static bool _isPreloadingAppOpenAd = false;

  /// True immediately after an interstitial is shown, until the *next*
  /// [maybeShowInterstitial] call consumes it — that next call is skipped
  /// outright regardless of cooldown/cap, enforcing "never two consecutive
  /// transitions" on top of the time-based cooldown.
  static bool _skipNextTransition = false;

  final AppStorageService _storage;
  final Random _random;

  AdService([AppStorageService? storage, Random? random])
    : _storage = storage ?? AppStorageService(),
      _random = random ?? Random();

  Future<bool> get _adsDisabled => _storage.isSubscriber();

  Duration get _nextCooldown => Duration(
    minutes: _kInterstitialCooldownMinMinutes +
        _random.nextInt(_kInterstitialCooldownMaxMinutes - _kInterstitialCooldownMinMinutes + 1),
  );

  /// Loads an interstitial into memory, ready for [maybeShowInterstitial] to
  /// show instantly later — call this once at app startup and again after
  /// each interstitial is shown/dismissed, so there's (almost) always one
  /// ready by the time the next eligible transition point fires.
  Future<void> preloadInterstitial() async {
    if (await _adsDisabled) return;
    if (_preloadedInterstitial != null || _isPreloadingInterstitial) return;
    _isPreloadingInterstitial = true;
    try {
      await InterstitialAd.load(
        adUnitId: AdConfig.interstitialUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            _preloadedInterstitial = ad;
            _isPreloadingInterstitial = false;
          },
          onAdFailedToLoad: (error) {
            developer.log('preloadInterstitial failed', name: 'AdService', error: error);
            _isPreloadingInterstitial = false;
          },
        ),
      );
    } catch (e, st) {
      developer.log('preloadInterstitial threw', name: 'AdService', error: e, stackTrace: st);
      _isPreloadingInterstitial = false;
    }
  }

  /// Shows the preloaded interstitial if every gate allows it: not a
  /// subscriber, the per-session cap ([kMaxInterstitialsPerSession]) isn't
  /// reached, the randomized 8-10 minute cooldown since the last one has
  /// passed, this isn't the transition immediately following one that just
  /// showed an ad, and one is actually preloaded. A no-op (never blocks or
  /// delays the caller's own navigation) in every other case — callers fire
  /// this and move on. Every trigger point in the app is expected to call
  /// this and nothing else; it is the single place these rules are enforced,
  /// so a new trigger point can never accidentally bypass them.
  Future<void> maybeShowInterstitial() async {
    if (await _adsDisabled) return;
    if (_interstitialsShownThisSession >= kMaxInterstitialsPerSession) return;

    if (_skipNextTransition) {
      _skipNextTransition = false;
      return;
    }

    final lastShown = await _storage.getLastInterstitialTimestamp();
    if (lastShown != null && DateTime.now().difference(lastShown) < _nextCooldown) {
      return;
    }

    final ad = _preloadedInterstitial;
    if (ad == null) {
      // Nothing ready this time — try to have one for the *next* eligible
      // moment instead of making the user wait on a cold load now.
      unawaited(preloadInterstitial());
      return;
    }
    _preloadedInterstitial = null;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        unawaited(preloadInterstitial());
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        unawaited(preloadInterstitial());
      },
    );

    _interstitialsShownThisSession++;
    _skipNextTransition = true;
    await _storage.setLastInterstitialTimestamp(DateTime.now());
    await ad.show();
  }

  Future<RewardedAd?> _loadRewardedAd() async {
    final completer = Completer<RewardedAd?>();
    try {
      await RewardedAd.load(
        adUnitId: AdConfig.rewardedUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) => completer.complete(ad),
          onAdFailedToLoad: (error) {
            developer.log('loadRewardedAd failed', name: 'AdService', error: error);
            completer.complete(null);
          },
        ),
      );
    } catch (e, st) {
      developer.log('loadRewardedAd threw', name: 'AdService', error: e, stackTrace: st);
      if (!completer.isCompleted) completer.complete(null);
    }
    return completer.future;
  }

  /// Loads and shows a rewarded ad. Returns `true` only if the user watched
  /// to completion — the SDK's `onUserEarnedReward` callback firing is the
  /// one signal that actually means that; closing early (with or without
  /// having watched) returns `false`. Deliberately not gated on
  /// [AppStorageService.isSubscriber] here — see this class's doc comment
  /// for why, and gate individual call sites instead where that's wanted.
  /// What "the reward" actually is (gracias, a temp theme unlock, a bonus
  /// mission, doubling another reward, ...) is entirely up to the caller —
  /// this method only handles showing the ad.
  Future<bool> showRewardedAd() async {
    final ad = await _loadRewardedAd();
    if (ad == null) return false;

    final completer = Completer<bool>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        if (!completer.isCompleted) completer.complete(false);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        if (!completer.isCompleted) completer.complete(false);
      },
    );

    await ad.show(
      onUserEarnedReward: (ad, reward) {
        if (!completer.isCompleted) completer.complete(true);
      },
    );

    return completer.future;
  }

  /// Loads an App Open ad into memory — call once at startup, and again
  /// after each one is shown/dismissed, same pattern as [preloadInterstitial].
  Future<void> preloadAppOpenAd() async {
    if (await _adsDisabled) return;
    if (_preloadedAppOpenAd != null || _isPreloadingAppOpenAd) return;
    _isPreloadingAppOpenAd = true;
    try {
      await AppOpenAd.load(
        adUnitId: AdConfig.appOpenUnitId,
        request: const AdRequest(),
        adLoadCallback: AppOpenAdLoadCallback(
          onAdLoaded: (ad) {
            _preloadedAppOpenAd = ad;
            _isPreloadingAppOpenAd = false;
          },
          onAdFailedToLoad: (error) {
            developer.log('preloadAppOpenAd failed', name: 'AdService', error: error);
            _isPreloadingAppOpenAd = false;
          },
        ),
      );
    } catch (e, st) {
      developer.log('preloadAppOpenAd threw', name: 'AdService', error: e, stackTrace: st);
      _isPreloadingAppOpenAd = false;
    }
  }

  /// Shows the preloaded App Open ad if eligible: not a subscriber, there
  /// *was* a previous recorded open to compare against (never on the very
  /// first-ever cold start — [previousOpenTimestamp] is `null` then), and
  /// either [kAppOpenAdMinHoursSinceLastOpen]+ hours have passed since that
  /// previous open or this is the first open of a new calendar day. Callers
  /// are responsible for the other two rules this doesn't (and can't, from
  /// here) enforce on its own: never right after the splash screen — call
  /// this only once Home/RootShell has actually mounted — and never when
  /// the app was opened by tapping a Proactive Guide notification, which
  /// `AppGate` checks separately before ever calling this.
  Future<void> maybeShowAppOpenAd({required DateTime? previousOpenTimestamp}) async {
    if (await _adsDisabled) return;
    if (previousOpenTimestamp == null) return;

    final now = DateTime.now();
    final hoursSinceLastOpen = now.difference(previousOpenTimestamp).inHours;
    final firstOpenToday = previousOpenTimestamp.year != now.year ||
        previousOpenTimestamp.month != now.month ||
        previousOpenTimestamp.day != now.day;
    if (hoursSinceLastOpen < kAppOpenAdMinHoursSinceLastOpen && !firstOpenToday) return;

    final ad = _preloadedAppOpenAd;
    if (ad == null) {
      unawaited(preloadAppOpenAd());
      return;
    }
    _preloadedAppOpenAd = null;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        unawaited(preloadAppOpenAd());
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        unawaited(preloadAppOpenAd());
      },
    );

    await ad.show();
  }
}
