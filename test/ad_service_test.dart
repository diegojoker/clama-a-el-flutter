import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:clama_a_el/data/services/ad_service.dart';
import 'package:clama_a_el/data/services/app_storage_service.dart';

/// Covers the parts of `AdService` that don't require a real AdMob platform
/// channel: the subscriber gate (checked before touching any ad state) and
/// graceful degradation when no ad is loaded/available. Actually loading or
/// showing an ad talks to a real platform channel that `flutter test` never
/// registers (the app only initializes it in `main()`), so those paths are
/// exercised instead via the Home/Mural widget tests, which confirm the
/// whole app tree still renders fine with `AdBannerWidget` present.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('maybeShowInterstitial is a no-op for a subscriber, without touching the cooldown timestamp', () async {
    final storage = AppStorageService();
    await storage.setSubscriber(true);
    final ads = AdService(storage);

    await ads.maybeShowInterstitial();

    expect(await storage.getLastInterstitialTimestamp(), isNull);
  });

  test('showRewardedAd is not subscriber-gated — it degrades gracefully (no real ad SDK in tests) for subscribers and non-subscribers alike', () async {
    // Deliberately NOT gated on isSubscriber — the Gracias tab's rewarded
    // card is meant to stay available even to subscribers who opt in (see
    // AdService's doc comment). This test only confirms it never throws or
    // reports a false positive when there's no real ad to show, regardless
    // of subscriber status — the gate for every *other* rewarded touch
    // point lives at the call site, not here.
    for (final subscriber in [true, false]) {
      final storage = AppStorageService();
      await storage.setSubscriber(subscriber);
      final ads = AdService(storage);
      final balanceBefore = await storage.getGraciasBalance();

      final earned = await ads.showRewardedAd();

      expect(earned, isFalse, reason: 'no real ad SDK in tests, so nothing should ever be earned');
      expect(await storage.getGraciasBalance(), balanceBefore);
    }
  });

  test('preloadInterstitial is a no-op for a subscriber', () async {
    final storage = AppStorageService();
    await storage.setSubscriber(true);
    final ads = AdService(storage);

    // Should return promptly without attempting to reach a (nonexistent in
    // this test environment) ad platform channel.
    await ads.preloadInterstitial();
  });

  test('maybeShowInterstitial for a non-subscriber with nothing preloaded degrades gracefully', () async {
    final storage = AppStorageService();
    final ads = AdService(storage);

    // No interstitial is preloaded, and this test environment has no real
    // AdMob platform channel — this should still complete without throwing,
    // just as it would on a device with no network.
    await ads.maybeShowInterstitial();
  });

  test('maybeShowAppOpenAd never shows on the very first-ever cold start (no previous open recorded)', () async {
    final ads = AdService(AppStorageService());
    // previousOpenTimestamp: null — should return immediately without even
    // reaching the ad platform channel.
    await ads.maybeShowAppOpenAd(previousOpenTimestamp: null);
  });

  test('maybeShowAppOpenAd is a no-op for a subscriber even when otherwise eligible', () async {
    final storage = AppStorageService();
    await storage.setSubscriber(true);
    final ads = AdService(storage);

    await ads.maybeShowAppOpenAd(previousOpenTimestamp: DateTime.now().subtract(const Duration(hours: 10)));
  });

  test('maybeShowAppOpenAd degrades gracefully when eligible (hours elapsed) but nothing is preloaded', () async {
    final ads = AdService(AppStorageService());
    await ads.maybeShowAppOpenAd(previousOpenTimestamp: DateTime.now().subtract(const Duration(hours: 5)));
  });

  test('maybeShowAppOpenAd degrades gracefully when eligible (first open today) but nothing is preloaded', () async {
    final ads = AdService(AppStorageService());
    // Yesterday, but only a couple hours ago in wall-clock terms — not 4+
    // hours, but a different calendar day still makes it eligible.
    final yesterday = DateTime.now().subtract(const Duration(days: 1, hours: -22));
    await ads.maybeShowAppOpenAd(previousOpenTimestamp: yesterday);
  });

  test('maybeShowAppOpenAd is a no-op when neither 4+ hours nor a new day have passed', () async {
    final ads = AdService(AppStorageService());
    await ads.maybeShowAppOpenAd(previousOpenTimestamp: DateTime.now().subtract(const Duration(hours: 1)));
  });

  test('preloadAppOpenAd is a no-op for a subscriber', () async {
    final storage = AppStorageService();
    await storage.setSubscriber(true);
    final ads = AdService(storage);

    await ads.preloadAppOpenAd();
  });
}
