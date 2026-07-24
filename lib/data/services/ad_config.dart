/// AdMob ad unit IDs. Every default here is one of Google's OFFICIAL TEST
/// ad unit IDs (https://developers.google.com/admob/android/test-ads) — per
/// explicit instruction, all development and testing must use these, never
/// Diego's real ones. Repeatedly clicking real ads while testing risks an
/// AdMob account ban for "invalid traffic" — non-negotiable.
///
/// Real IDs are injected only at release-build time via `--dart-define`
/// (e.g. `--dart-define=ADMOB_BANNER_UNIT_ID=ca-app-pub-...`), the same
/// pattern `AnthropicService` uses for its API key — this keeps them out of
/// committed source. The one exception is the native AdMob **App ID**
/// (`android/app/src/main/AndroidManifest.xml`'s
/// `com.google.android.gms.ads.APPLICATION_ID` meta-data) — that's read by
/// the Android SDK before Dart even starts, so `--dart-define` can't reach
/// it; swap that value manually in the manifest before a release build.
class AdConfig {
  static const bannerUnitId = String.fromEnvironment(
    'ADMOB_BANNER_UNIT_ID',
    defaultValue: 'ca-app-pub-3940256099942544/6300978111',
  );
  static const interstitialUnitId = String.fromEnvironment(
    'ADMOB_INTERSTITIAL_UNIT_ID',
    defaultValue: 'ca-app-pub-3940256099942544/1033173712',
  );
  static const rewardedUnitId = String.fromEnvironment(
    'ADMOB_REWARDED_UNIT_ID',
    defaultValue: 'ca-app-pub-3940256099942544/5224354917',
  );

  /// Google's official test ID for App Open ads — not one of the 4 IDs
  /// Diego provided (only banner/interstitial/rewarded/app ID were given),
  /// but the same publicly documented Google test inventory, so the same
  /// "test IDs only until everything's verified working" rule still holds.
  static const appOpenUnitId = String.fromEnvironment(
    'ADMOB_APP_OPEN_UNIT_ID',
    defaultValue: 'ca-app-pub-3940256099942544/9257395921',
  );
}
