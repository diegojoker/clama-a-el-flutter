import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:posthog_flutter/posthog_flutter.dart';

const _kPostHogApiKey = 'phc_tmdytVjMuJXHHfaDj7UqJNVB4ocqMqUEp7SXdeFroyFt';
const _kPostHogHost = 'https://us.i.posthog.com';

/// Thin wrapper around the PostHog SDK — centralizes the event names and
/// property keys tracked across the app so call sites don't repeat them.
///
/// Every method swallows its own errors: some call sites `await` these
/// (e.g. onboarding completion, app startup) so events fire before
/// navigating on, and telemetry — whether a dropped network call, a missing
/// platform channel in tests, or PostHog being down — must never be able to
/// block or crash a real user flow.
class AnalyticsService {
  static final AnalyticsService _instance = AnalyticsService._();
  factory AnalyticsService() => _instance;
  AnalyticsService._();

  /// Under `flutter test`, PostHog's method channel calls hang forever
  /// instead of throwing (there's no real platform on the other end, and
  /// unlike a normal missing-plugin case this leaves an uncancellable
  /// native invocation pending) — so `flutter test` sets this env var, and
  /// we skip calling PostHog at all rather than leak a pending Timer that
  /// fails the test harness's "no timers left running" check.
  bool get _isRunningInFlutterTest => Platform.environment.containsKey('FLUTTER_TEST');

  Future<void> _guard(Future<void> Function() action) async {
    if (_isRunningInFlutterTest) return;
    try {
      // A hard ceiling, not just a try/catch: a hung native call would
      // otherwise block whatever real user flow awaited it (onboarding
      // completion, app startup...) for however long it takes to fail.
      await action().timeout(const Duration(seconds: 3));
    } catch (e) {
      debugPrint('AnalyticsService: ignoring failed call — $e');
    }
  }

  Future<void> init() => _guard(() async {
        final config = PostHogConfig(_kPostHogApiKey)
          ..host = _kPostHogHost
          ..captureApplicationLifecycleEvents = true;
        await Posthog().setup(config);
      });

  /// Identifies the current user by the name they chose during onboarding.
  Future<void> identify(String userName) => _guard(() => Posthog().identify(userId: userName));

  Future<void> appOpened() => _guard(() => Posthog().capture(eventName: 'app_opened'));

  Future<void> onboardingCompleted({String? mood, String? tradition}) => _guard(() => Posthog().capture(
        eventName: 'onboarding_completed',
        properties: {
          'mood': ?mood,
          'tradition': ?tradition,
        },
      ));

  Future<void> verseRevealed() => _guard(() => Posthog().capture(eventName: 'verse_revealed'));

  Future<void> chatStarted({String? mood, required int graciasSpent}) => _guard(() => Posthog().capture(
        eventName: 'chat_started',
        properties: {
          'mood': ?mood,
          'gracias_spent': graciasSpent,
        },
      ));

  Future<void> prayerSent() => _guard(() => Posthog().capture(eventName: 'prayer_sent'));

  Future<void> graciasEarned(String action) => _guard(() => Posthog().capture(
        eventName: 'gracias_earned',
        properties: {'action': action},
      ));

  Future<void> graciasSpent(String feature) => _guard(() => Posthog().capture(
        eventName: 'gracias_spent',
        properties: {'feature': feature},
      ));

  Future<void> widgetStoreOpened() => _guard(() => Posthog().capture(eventName: 'widget_store_opened'));

  Future<void> streakCompleted(int streak) => _guard(() => Posthog().capture(
        eventName: 'streak_completed',
        properties: {'streak': streak},
      ));
}
