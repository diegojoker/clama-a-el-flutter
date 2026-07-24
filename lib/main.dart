import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:workmanager/workmanager.dart';
import 'app.dart';
import 'core/theme/theme_controller.dart';
import 'data/services/ad_service.dart';
import 'data/services/analytics_service.dart';
import 'data/services/app_storage_service.dart';
import 'data/services/proactive_guide_service.dart';

/// Unique name for the periodic background check — see [callbackDispatcher].
const kProactiveGuideTaskName = 'proactive_guide_check';

/// Entry point workmanager invokes in a background isolate. Must stay a
/// top-level function (not a class method) with this exact pragma, or
/// Android can't find it when the task fires with the app not running.
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task == kProactiveGuideTaskName) {
      await ProactiveGuideService().evaluateAndTrigger();
    }
    return true;
  });
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es');
  await ThemeController.instance.load();

  // Not awaited — analytics is best-effort and must never delay the first
  // frame (AnalyticsService guards/times out internally, so a slow or
  // missing network can't leak an unhandled rejection either).
  AnalyticsService().init().then((_) async {
    final userName = await AppStorageService().getStoredUserName();
    if (userName != null) AnalyticsService().identify(userName);
    AnalyticsService().appOpened();
  });

  // Not awaited — ad SDK init and the first interstitial/App Open preloads
  // are both best-effort background work that must never delay the first
  // frame. AdService itself re-checks the subscriber gate before ever
  // showing anything, so this is safe to kick off unconditionally here.
  MobileAds.instance.initialize().then((_) {
    AdService().preloadInterstitial();
    AdService().preloadAppOpenAd();
  });

  // Proactive Guide Fase 1 — Android only for now. Runs roughly every 12h;
  // WorkManager doesn't guarantee exact timing (battery optimization, Doze),
  // that's expected for a periodic background check like this one.
  if (Platform.isAndroid) {
    Workmanager().initialize(callbackDispatcher);
    Workmanager().registerPeriodicTask(
      kProactiveGuideTaskName,
      kProactiveGuideTaskName,
      frequency: const Duration(hours: 12),
    );
  }

  runApp(const ClamaAElApp());
}
