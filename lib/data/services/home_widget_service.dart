import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import '../models/verse.dart';

/// Kotlin class names of the 3 registered `AppWidgetProvider`s, relative to
/// the app's package — see `android/app/src/main/kotlin/.../widget/`.
///
/// `HomeWidget.updateWidget(androidName: ...)` resolves the real class as
/// `context.packageName + "." + androidName` (see home_widget's own
/// `HomeWidgetPlugin.kt`), so this **must** include the `widget.` segment —
/// the providers live in the `.widget` sub-package, not directly under the
/// app package. Omitting it is exactly what caused a real
/// `ClassNotFoundException: <package>.ClamaWidgetSmallProvider` (missing
/// `.widget.`) and the resulting "Can't load widget" on-device.
const kWidgetProviderNames = [
  'widget.ClamaWidgetSmallProvider',
  'widget.ClamaWidgetMediumProvider',
  'widget.ClamaWidgetLargeProvider',
];

/// Outcome of a [HomeWidgetService.syncAll] call — every step's own success
/// flag, kept around so a caller (in practice, the "Diagnóstico Widget"
/// screen in Ajustes) can display exactly what the native side acknowledged
/// instead of just "it didn't crash".
class WidgetSyncResult {
  final bool? verseTextSaved;
  final bool? verseReferenceSaved;
  final bool? widgetThemeSaved;
  final bool? tempUnlockExpirySaved;

  /// Provider class name -> `updateWidget`'s return value.
  final Map<String, bool?> updateResults;
  final DateTime at;

  const WidgetSyncResult({
    required this.verseTextSaved,
    required this.verseReferenceSaved,
    required this.widgetThemeSaved,
    required this.tempUnlockExpirySaved,
    required this.updateResults,
    required this.at,
  });
}

/// Pushes verse/theme data to the native Android home-screen widgets via the
/// `home_widget` plugin and asks each provider to redraw. Callers pass in
/// whatever they already have in memory (the currently displayed verse, the
/// selected theme) rather than this service re-deriving it, so the widget
/// never drifts from what's shown in the app. A no-op on platforms without a
/// widget implementation (iOS/desktop) — `updateWidget` calls for an
/// Android-only provider name simply do nothing there.
///
/// Every step logs via [debugPrint] (visible in `flutter run`'s console, or
/// `adb logcat` under the `flutter` tag) — this is a "Can't load widget"
/// diagnostic aid: it shows exactly which keys were saved, what the native
/// side acknowledged back, and surfaces (instead of silently swallowing)
/// anything that throws.
class HomeWidgetService {
  Future<void> syncVerse({required Verse verse}) async {
    try {
      await _saveWidgetData('verse_text', verse.text);
      await _saveWidgetData('verse_reference', verse.reference);
      await _refreshAll();
    } catch (e, st) {
      debugPrint('[HomeWidgetService] syncVerse FAILED: $e\n$st');
      rethrow;
    }
  }

  Future<void> syncTheme(String themeId) async {
    try {
      await _saveWidgetData('widget_theme', themeId);
      await _refreshAll();
    } catch (e, st) {
      debugPrint('[HomeWidgetService] syncTheme FAILED: $e\n$st');
      rethrow;
    }
  }

  /// Saves verse + theme together and refreshes once at the end. Callers
  /// that have both values in hand (Widget Store, "Añadir widget") must use
  /// this instead of awaiting [syncVerse] and [syncTheme] side by side —
  /// firing both independently races two concurrent `_refreshAll` loops,
  /// so the native widget can redraw mid-save with only half the new data
  /// (the likely cause of "Can't load widget" after applying a theme).
  ///
  /// [tempUnlockExpiresAt] is [themeId]'s temp-unlock expiration when it was
  /// unlocked via a rewarded ad rather than purchased outright — pass
  /// `null` for a permanently-unlocked or free theme. This is **always**
  /// written (as `"0"` when `null`), never just omitted, so applying a
  /// permanent theme after a previous temp-unlocked one correctly clears
  /// the stale expiry — otherwise the native widget would keep enforcing an
  /// old 24h window that no longer applies to what's actually selected now.
  /// `ClamaWidgetRenderer.kt` reads this same key on every native redraw
  /// (not just when the app is open) to fall back to "clasico" once it's
  /// passed — see that file for why this can't just be a Flutter-side check.
  Future<WidgetSyncResult> syncAll({
    required Verse verse,
    required String themeId,
    DateTime? tempUnlockExpiresAt,
  }) async {
    try {
      final verseTextSaved = await _saveWidgetData('verse_text', verse.text);
      final verseReferenceSaved = await _saveWidgetData('verse_reference', verse.reference);
      final widgetThemeSaved = await _saveWidgetData('widget_theme', themeId);
      final tempUnlockExpirySaved = await _saveWidgetData(
        'temp_unlock_expires_at',
        (tempUnlockExpiresAt?.millisecondsSinceEpoch ?? 0).toString(),
      );
      final updateResults = await _refreshAll();
      return WidgetSyncResult(
        verseTextSaved: verseTextSaved,
        verseReferenceSaved: verseReferenceSaved,
        widgetThemeSaved: widgetThemeSaved,
        tempUnlockExpirySaved: tempUnlockExpirySaved,
        updateResults: updateResults,
        at: DateTime.now(),
      );
    } catch (e, st) {
      debugPrint('[HomeWidgetService] syncAll FAILED: $e\n$st');
      rethrow;
    }
  }

  /// Reads back whatever is currently saved for the widget keys — a live
  /// snapshot of what the native side would read on its next `onUpdate`,
  /// used by the "Diagnóstico Widget" screen.
  Future<Map<String, String?>> readCurrentData() async {
    final verseText = await HomeWidget.getWidgetData<String>('verse_text');
    final verseReference = await HomeWidget.getWidgetData<String>('verse_reference');
    final widgetTheme = await HomeWidget.getWidgetData<String>('widget_theme');
    final tempUnlockExpiresAt = await HomeWidget.getWidgetData<String>('temp_unlock_expires_at');
    return {
      'verse_text': verseText,
      'verse_reference': verseReference,
      'widget_theme': widgetTheme,
      'temp_unlock_expires_at': tempUnlockExpiresAt,
    };
  }

  Future<bool?> _saveWidgetData(String key, String value) async {
    final ok = await HomeWidget.saveWidgetData<String>(key, value);
    debugPrint('[HomeWidgetService] saveWidgetData("$key" = "$value") -> $ok');
    return ok;
  }

  Future<Map<String, bool?>> _refreshAll() async {
    final results = <String, bool?>{};
    for (final name in kWidgetProviderNames) {
      final ok = await HomeWidget.updateWidget(androidName: name);
      debugPrint('[HomeWidgetService] updateWidget(androidName: "$name") -> $ok');
      results[name] = ok;
    }
    return results;
  }

  /// Requests the launcher pin the medium widget directly to the home
  /// screen (Android 8+, launcher-dependent). Returns `false` when
  /// unsupported, so the caller can fall back to manual instructions.
  Future<bool> requestPin() async {
    final supported = await HomeWidget.isRequestPinWidgetSupported() ?? false;
    debugPrint('[HomeWidgetService] isRequestPinWidgetSupported -> $supported');
    if (!supported) return false;
    try {
      await HomeWidget.requestPinWidget(androidName: 'widget.ClamaWidgetMediumProvider');
      debugPrint('[HomeWidgetService] requestPinWidget(androidName: "widget.ClamaWidgetMediumProvider") -> requested');
    } catch (e, st) {
      debugPrint('[HomeWidgetService] requestPinWidget FAILED: $e\n$st');
      rethrow;
    }
    return true;
  }
}
