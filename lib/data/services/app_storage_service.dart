import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_theme_mode.dart';
import '../models/diario_entry.dart';
import '../models/verse.dart';

enum BibleTranslation {
  nvi,
  reinaValera1960,
  dhh;

  static BibleTranslation fromStorageKey(String? key) {
    switch (key) {
      case 'NVI':
        return BibleTranslation.nvi;
      case 'DHH':
        return BibleTranslation.dhh;
      default:
        return BibleTranslation.reinaValera1960;
    }
  }

  String get storageKey => switch (this) {
    BibleTranslation.nvi => 'NVI',
    BibleTranslation.reinaValera1960 => 'RV1960',
    BibleTranslation.dhh => 'DHH',
  };

  String get label => switch (this) {
    BibleTranslation.nvi => 'Nueva Versión Internacional',
    BibleTranslation.reinaValera1960 => 'Reina Valera 1960',
    BibleTranslation.dhh => 'Dios Habla Hoy',
  };
}

/// Local persistence, ported from the reference app's `localStorage`
/// (`src/lib/storage.ts`, `src/hooks/useStreak.ts`,
/// `src/components/VerseCard.tsx`). Keys keep the original `vdd:` prefix.
class AppStorageService {
  static const _kUserName = 'vdd:user_name';
  static const _kGraciasBalance = 'vdd:gracias_balance';
  static const _kCurrentMood = 'vdd:current_mood';
  static const _kStreakCount = 'vdd:streak_count';
  static const _kStreakLastOpen = 'vdd:streak_last_open';
  static const _kVerseRevealedDate = 'vdd:verseRevealedDate';
  static const _kDailyMissionDate = 'vdd:daily_mission_date';
  static const _kDailyMissionBonusDate = 'vdd:daily_mission_bonus_date';
  static const _kDailyMissionDoubledDate = 'vdd:daily_mission_doubled_date';
  static const _kDiario = 'vdd:diario';
  static const _kClaimedGraciasActions = 'vdd:gracias_claimed_actions';
  static const _kOnboarded = 'vdd:onboarded';
  static const _kInitialGraciasGiven = 'vdd:initial_gracias_given';
  static const _kTradition = 'vdd:tradition';
  static const _kNotificationEnabled = 'vdd:notification_enabled';
  static const _kMuralNotificationsEnabled = 'vdd:mural_notifications_enabled';
  static const _kNotificationTime = 'vdd:notification_time';
  static const _kBibleTranslation = 'vdd:bible_translation';
  static const _kTheme = 'vdd:theme';
  static const _kProfileImagePath = 'vdd:profile_image_path';
  static const _kSavedVerses = 'vdd:saved_verses';
  static const _kWidgetTheme = 'vdd:widget_theme';
  static const _kUnlockedThemes = 'vdd:unlocked_themes';
  static const _kLastOpenTimestamp = 'vdd:last_open_timestamp';
  static const _kMoodHistory = 'vdd:mood_history';
  static const _kLastProactiveDate = 'vdd:last_proactive_date';
  static const _kPendingProactiveMessage = 'vdd:pending_proactive_message';
  static const _kPendingProactiveTimestamp = 'vdd:pending_proactive_timestamp';
  static const _kLastCheckedMoodForProactive =
      'vdd:last_checked_mood_proactive';
  static const _kConversationMemory = 'vdd:conversation_memory';
  static const _kLastHablarOpenDate = 'vdd:last_hablar_open_date';
  static const _kIsSubscriber = 'vdd:is_subscriber';
  static const _kLastInterstitialTimestamp = 'vdd:last_interstitial_timestamp';
  static const _kFirstInstallDate = 'vdd:first_install_date';
  static const _kTempWidgetUnlocks = 'vdd:temp_widget_unlocks';

  static const kDefaultWidgetTheme = 'clasico';

  static const kInitialGraciasBalance = 30;

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  String _todayISO([DateTime? date]) {
    final d = date ?? DateTime.now();
    return '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  int _daysBetween(String a, String b) {
    final da = DateTime.parse('${a}T00:00:00');
    final db = DateTime.parse('${b}T00:00:00');
    return (db.difference(da).inHours / 24).round();
  }

  Future<String> getUserName() async {
    final prefs = await _prefs;
    return prefs.getString(_kUserName) ?? 'Hijo de Dios';
  }

  /// Like [getUserName], but returns `null` instead of the placeholder when
  /// no name has been saved yet — used to decide whether to identify the
  /// user in analytics.
  Future<String?> getStoredUserName() async {
    final prefs = await _prefs;
    return prefs.getString(_kUserName);
  }

  Future<void> setUserName(String name) async {
    final prefs = await _prefs;
    await prefs.setString(_kUserName, name);
  }

  /// Reads the gracias balance, initializing it to [kInitialGraciasBalance]
  /// on the very first read. Gated on [_kInitialGraciasGiven] so the initial
  /// grant is only ever credited once per real install — if that flag is
  /// already set, a missing balance reads as 0 instead of being re-seeded.
  Future<int> getGraciasBalance() async {
    final prefs = await _prefs;
    final stored = prefs.getInt(_kGraciasBalance);
    if (stored != null) return stored;
    if (prefs.getBool(_kInitialGraciasGiven) ?? false) return 0;
    await prefs.setInt(_kGraciasBalance, kInitialGraciasBalance);
    await prefs.setBool(_kInitialGraciasGiven, true);
    return kInitialGraciasBalance;
  }

  Future<void> setGraciasBalance(int value) async {
    final prefs = await _prefs;
    await prefs.setInt(_kGraciasBalance, value);
  }

  /// Deducts [amount] gracias if the balance covers it, persisting the
  /// result. Returns `false` (balance untouched) when funds are insufficient.
  Future<bool> spendGracias(int amount) async {
    final balance = await getGraciasBalance();
    if (balance < amount) return false;
    await setGraciasBalance(balance - amount);
    return true;
  }

  /// Adds [amount] gracias to the balance, persisting the result, and
  /// returns the new balance.
  Future<int> earnGracias(int amount) async {
    final balance = await getGraciasBalance();
    final newBalance = balance + amount;
    await setGraciasBalance(newBalance);
    return newBalance;
  }

  Future<String?> getCurrentMood() async {
    final prefs = await _prefs;
    return prefs.getString(_kCurrentMood);
  }

  Future<void> setCurrentMood(String label) async {
    final prefs = await _prefs;
    await prefs.setString(_kCurrentMood, label);
    await _recordMoodHistoryEntry(label);
  }

  /// Upserts today's entry in the mood history (one entry per calendar day —
  /// picking a mood again later the same day just overwrites it) and trims
  /// anything older than 7 days. Feeds [ProactiveGuideService]'s "3 días
  /// seguidos con ánimo negativo" trigger.
  Future<void> _recordMoodHistoryEntry(String mood) async {
    final prefs = await _prefs;
    final today = _todayISO();
    final history = await getMoodHistory();
    history.removeWhere((e) => e.date == today);
    history.add((date: today, mood: mood));
    history.sort((a, b) => a.date.compareTo(b.date));
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    final trimmed = history
        .where((e) => DateTime.parse('${e.date}T00:00:00').isAfter(cutoff))
        .toList();
    await prefs.setStringList(
      _kMoodHistory,
      trimmed.map((e) => '${e.date}|${e.mood}').toList(),
    );
  }

  /// Chronological (oldest first) mood-per-day history, most recent 7 days.
  Future<List<({String date, String mood})>> getMoodHistory() async {
    final prefs = await _prefs;
    final raw = prefs.getStringList(_kMoodHistory) ?? const [];
    return raw.map((entry) {
      final parts = entry.split('|');
      return (date: parts[0], mood: parts.sublist(1).join('|'));
    }).toList();
  }

  /// Mirrors `useStreak`: increments on a new consecutive day, resets on a
  /// gap. The returned `isNewDay` flag is `true` when today's streak was
  /// just marked for the first time (as opposed to an already-counted
  /// re-open on the same day) — used to fire the `streak_completed` event
  /// exactly once per day.
  Future<(int count, bool isNewDay)> bumpAndGetStreak() async {
    final prefs = await _prefs;
    final today = _todayISO();
    final lastOpen = prefs.getString(_kStreakLastOpen);
    final prevCount = prefs.getInt(_kStreakCount);
    final alreadyToday = lastOpen == today;

    int nextCount;
    if (lastOpen == null || prevCount == null) {
      nextCount = 1;
    } else if (alreadyToday) {
      nextCount = prevCount;
    } else {
      final gap = _daysBetween(lastOpen, today);
      if (gap == 1) {
        nextCount = prevCount + 1;
      } else if (gap > 1) {
        nextCount = 1;
      } else {
        nextCount = prevCount;
      }
    }

    await prefs.setInt(_kStreakCount, nextCount);
    await prefs.setString(_kStreakLastOpen, today);
    return (nextCount, !alreadyToday);
  }

  /// Reads the current streak without bumping it — for display-only
  /// surfaces (e.g. the profile screen) that shouldn't mutate streak state
  /// as a side effect of being opened.
  Future<int> getStreakCount() async {
    final prefs = await _prefs;
    return prefs.getInt(_kStreakCount) ?? 0;
  }

  Future<bool> isVerseRevealedToday() async {
    final prefs = await _prefs;
    final stored = prefs.getString(_kVerseRevealedDate);
    return stored == _todayISO();
  }

  Future<void> markVerseRevealedToday() async {
    final prefs = await _prefs;
    await prefs.setString(_kVerseRevealedDate, _todayISO());
  }

  Future<bool> isDailyMissionCompletedToday() async {
    final prefs = await _prefs;
    return prefs.getString(_kDailyMissionDate) == _todayISO();
  }

  /// Marks today's daily mission (from "Descubrir" on the streak calendar)
  /// complete and credits [reward] gracias. A no-op — returns `false`,
  /// balance untouched — if today's mission was already completed, so
  /// re-opening the page doesn't pay out twice.
  Future<bool> completeDailyMission({int reward = 5}) async {
    if (await isDailyMissionCompletedToday()) return false;
    final prefs = await _prefs;
    await prefs.setString(_kDailyMissionDate, _todayISO());
    await earnGracias(reward);
    return true;
  }

  /// A second, ad-unlockable reflection prompt offered once the main daily
  /// mission is already done — its own independent daily gate, so it can't
  /// be claimed more than once a day regardless of how many times the
  /// unlock ad is watched.
  Future<bool> isDailyMissionBonusCompletedToday() async {
    final prefs = await _prefs;
    return prefs.getString(_kDailyMissionBonusDate) == _todayISO();
  }

  Future<bool> completeDailyMissionBonus({required int reward}) async {
    if (await isDailyMissionBonusCompletedToday()) return false;
    final prefs = await _prefs;
    await prefs.setString(_kDailyMissionBonusDate, _todayISO());
    await earnGracias(reward);
    return true;
  }

  /// Whether today's main daily mission reward was already doubled (via a
  /// rewarded ad, offered right after completing it) — guards against
  /// doubling it more than once the same day.
  Future<bool> isDailyMissionRewardDoubledToday() async {
    final prefs = await _prefs;
    return prefs.getString(_kDailyMissionDoubledDate) == _todayISO();
  }

  /// Credits [reward] again (doubling the original payout) and marks today
  /// as doubled. Returns `false` (no-op) if already doubled today.
  Future<bool> doubleDailyMissionReward({required int reward}) async {
    if (await isDailyMissionRewardDoubledToday()) return false;
    final prefs = await _prefs;
    await prefs.setString(_kDailyMissionDoubledDate, _todayISO());
    await earnGracias(reward);
    return true;
  }

  Future<List<DiarioEntry>> getDiarioEntries() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_kDiario);
    if (raw == null) return [];
    final list = json.decode(raw) as List<dynamic>;
    return list
        .map((e) => DiarioEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Prepends [entry] to the saved history (most recent first).
  Future<void> addDiarioEntry(DiarioEntry entry) async {
    final prefs = await _prefs;
    final entries = await getDiarioEntries();
    entries.insert(0, entry);
    await prefs.setString(
      _kDiario,
      json.encode(entries.map((e) => e.toJson()).toList()),
    );
  }

  Future<Set<String>> getClaimedGraciasActions() async {
    final prefs = await _prefs;
    return (prefs.getStringList(_kClaimedGraciasActions) ?? []).toSet();
  }

  /// Grants [amount] gracias for the free-to-earn action [actionId] on the
  /// Gracias tab. Returns `false` (no-op) if that action was already
  /// claimed, so each one only ever pays out once.
  Future<bool> claimGraciasAction(String actionId, int amount) async {
    final prefs = await _prefs;
    final claimed = await getClaimedGraciasActions();
    if (claimed.contains(actionId)) return false;
    await earnGracias(amount);
    await prefs.setStringList(_kClaimedGraciasActions, [...claimed, actionId]);
    return true;
  }

  Future<bool> getOnboarded() async {
    final prefs = await _prefs;
    return prefs.getBool(_kOnboarded) ?? false;
  }

  Future<void> setOnboarded(bool value) async {
    final prefs = await _prefs;
    await prefs.setBool(_kOnboarded, value);
  }

  Future<String?> getTradition() async {
    final prefs = await _prefs;
    return prefs.getString(_kTradition);
  }

  Future<void> setTradition(String tradition) async {
    final prefs = await _prefs;
    await prefs.setString(_kTradition, tradition);
  }

  Future<bool> getNotificationEnabled() async {
    final prefs = await _prefs;
    return prefs.getBool(_kNotificationEnabled) ?? true;
  }

  Future<void> setNotificationEnabled(bool value) async {
    final prefs = await _prefs;
    await prefs.setBool(_kNotificationEnabled, value);
  }

  /// Preference only for now — no remote push backend yet to actually
  /// deliver Mural activity notifications.
  Future<bool> getMuralNotificationsEnabled() async {
    final prefs = await _prefs;
    return prefs.getBool(_kMuralNotificationsEnabled) ?? true;
  }

  Future<void> setMuralNotificationsEnabled(bool value) async {
    final prefs = await _prefs;
    await prefs.setBool(_kMuralNotificationsEnabled, value);
  }

  /// Stored as "HH:mm" (24h).
  Future<String> getNotificationTime() async {
    final prefs = await _prefs;
    return prefs.getString(_kNotificationTime) ?? '08:00';
  }

  Future<void> setNotificationTime(String time) async {
    final prefs = await _prefs;
    await prefs.setString(_kNotificationTime, time);
  }

  Future<BibleTranslation> getBibleTranslation() async {
    final prefs = await _prefs;
    return BibleTranslation.fromStorageKey(prefs.getString(_kBibleTranslation));
  }

  Future<void> setBibleTranslation(BibleTranslation translation) async {
    final prefs = await _prefs;
    await prefs.setString(_kBibleTranslation, translation.storageKey);
  }

  Future<AppThemeMode> getThemeMode() async {
    final prefs = await _prefs;
    return AppThemeMode.fromStorageKey(prefs.getString(_kTheme));
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    final prefs = await _prefs;
    await prefs.setString(_kTheme, mode.storageKey);
  }

  /// Path to the user's chosen profile photo, already copied into the app's
  /// own documents directory (see [SettingsPage._pickProfileImage]) — never
  /// the picker's original cache path, which the OS can clear at any time.
  Future<String?> getProfileImagePath() async {
    final prefs = await _prefs;
    return prefs.getString(_kProfileImagePath);
  }

  Future<void> setProfileImagePath(String path) async {
    final prefs = await _prefs;
    await prefs.setString(_kProfileImagePath, path);
  }

  Future<List<Verse>> getSavedVerses() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_kSavedVerses);
    if (raw == null) return [];
    final list = json.decode(raw) as List<dynamic>;
    return list.map((e) => Verse.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Saves [verse] for later (e.g. from Explorar's AI search results) —
  /// always free, unlike gracias-earning actions. Prepends to the list and
  /// returns `false` (no-op) if a verse with the same reference is already
  /// saved, so tapping "Guardar" twice doesn't duplicate it.
  Future<bool> saveVerse(Verse verse) async {
    final prefs = await _prefs;
    final saved = await getSavedVerses();
    if (saved.any((v) => v.reference == verse.reference)) return false;
    saved.insert(0, verse);
    await prefs.setString(
      _kSavedVerses,
      json.encode(saved.map((v) => v.toJson()).toList()),
    );
    return true;
  }

  /// Removes the saved verse with [reference], for "Mis Versículos".
  Future<void> removeSavedVerse(String reference) async {
    final prefs = await _prefs;
    final saved = await getSavedVerses();
    saved.removeWhere((v) => v.reference == reference);
    await prefs.setString(
      _kSavedVerses,
      json.encode(saved.map((v) => v.toJson()).toList()),
    );
  }

  Future<String> getWidgetTheme() async {
    final prefs = await _prefs;
    return prefs.getString(_kWidgetTheme) ?? kDefaultWidgetTheme;
  }

  Future<void> setWidgetTheme(String themeId) async {
    final prefs = await _prefs;
    await prefs.setString(_kWidgetTheme, themeId);
  }

  /// Themes unlocked with gracias — [kDefaultWidgetTheme] is always
  /// included since it's free.
  Future<Set<String>> getUnlockedThemes() async {
    final prefs = await _prefs;
    final stored = prefs.getStringList(_kUnlockedThemes) ?? const [];
    return {kDefaultWidgetTheme, ...stored};
  }

  Future<void> unlockTheme(String themeId) async {
    final prefs = await _prefs;
    final unlocked = await getUnlockedThemes();
    await prefs.setStringList(_kUnlockedThemes, [...unlocked, themeId]);
  }

  /// Clears the keys that gate onboarding and the profile it collects, so
  /// the app behaves like a fresh install on next launch. Temporary
  /// developer utility — wired to "Reset onboarding" in Ajustes.
  Future<void> resetOnboarding() async {
    final prefs = await _prefs;
    await prefs.remove(_kOnboarded);
    await prefs.remove(_kUserName);
    await prefs.remove(_kCurrentMood);
    await prefs.remove(_kTradition);
    await prefs.remove(_kGraciasBalance);
    await prefs.remove(_kInitialGraciasGiven);
  }

  // --- Proactive Guide (Fase 1, local-only) ---------------------------

  /// Stamped once per cold app start (see `AppGate`) — the baseline for the
  /// "ausencia" trigger (2+ días sin abrir la app).
  Future<void> recordAppOpen() async {
    final prefs = await _prefs;
    await prefs.setInt(
      _kLastOpenTimestamp,
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  Future<DateTime?> getLastOpenTimestamp() async {
    final prefs = await _prefs;
    final ms = prefs.getInt(_kLastOpenTimestamp);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// Date (`YYYY-MM-DD`) the last proactive trigger fired — at most one per
  /// day, checked by [ProactiveGuideService].
  Future<String?> getLastProactiveDate() async {
    final prefs = await _prefs;
    return prefs.getString(_kLastProactiveDate);
  }

  Future<void> setLastProactiveDate(String isoDate) async {
    final prefs = await _prefs;
    await prefs.setString(_kLastProactiveDate, isoDate);
  }

  /// The mood [ProactiveGuideService] saw the last time it evaluated the
  /// "cambio de ánimo" trigger — compared against the current mood to
  /// detect a change since then.
  Future<String?> getLastCheckedMoodForProactive() async {
    final prefs = await _prefs;
    return prefs.getString(_kLastCheckedMoodForProactive);
  }

  Future<void> setLastCheckedMoodForProactive(String mood) async {
    final prefs = await _prefs;
    await prefs.setString(_kLastCheckedMoodForProactive, mood);
  }

  /// A proactive message waiting to be shown as the guide's opening line
  /// next time Hablar opens (see `HablarPage._load`).
  Future<void> setPendingProactiveMessage(String message) async {
    final prefs = await _prefs;
    await prefs.setString(_kPendingProactiveMessage, message);
    await prefs.setInt(
      _kPendingProactiveTimestamp,
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  /// Returns the pending message and when it was queued, or `null` if none
  /// is waiting. Does not clear it — callers that consume the message must
  /// call [clearPendingProactiveMessage] themselves.
  Future<({String message, DateTime queuedAt})?>
  getPendingProactiveMessage() async {
    final prefs = await _prefs;
    final message = prefs.getString(_kPendingProactiveMessage);
    final ms = prefs.getInt(_kPendingProactiveTimestamp);
    if (message == null || ms == null) return null;
    return (
      message: message,
      queuedAt: DateTime.fromMillisecondsSinceEpoch(ms),
    );
  }

  Future<void> clearPendingProactiveMessage() async {
    final prefs = await _prefs;
    await prefs.remove(_kPendingProactiveMessage);
    await prefs.remove(_kPendingProactiveTimestamp);
  }

  /// Rotating list of short, AI-generated summaries of past Hablar sessions
  /// (see `ConversationMemoryService`) — feeds `GuideService`'s cross-session
  /// memory so the guide can reference past conversations naturally. Oldest
  /// first; capped at [kConversationMemoryLimit] so it never grows
  /// unbounded or bloats the system prompt.
  static const kConversationMemoryLimit = 5;

  Future<List<String>> getConversationMemory() async {
    final prefs = await _prefs;
    return prefs.getStringList(_kConversationMemory) ?? const [];
  }

  Future<void> addConversationMemory(String summary) async {
    final prefs = await _prefs;
    final updated = [...await getConversationMemory(), summary];
    while (updated.length > kConversationMemoryLimit) {
      updated.removeAt(0);
    }
    await prefs.setStringList(_kConversationMemory, updated);
  }

  /// True the first time Hablar is opened on a given calendar day; stamps
  /// today's date as a side effect, so a second open the same day returns
  /// `false`. Drives the mood-based daily check-in tone (see
  /// `HablarPage._load`) — independent of `vdd:last_open_timestamp`, which
  /// tracks app-wide cold starts rather than Hablar specifically.
  Future<bool> checkAndMarkFirstHablarOpenToday() async {
    final prefs = await _prefs;
    final today = _todayISO();
    final last = prefs.getString(_kLastHablarOpenDate);
    await prefs.setString(_kLastHablarOpenDate, today);
    return last != today;
  }

  /// Gate checked before showing any ad (banner, interstitial, or
  /// rewarded) — see `AdService`. There's no payment system yet, so this
  /// always reads `false` today; the check exists everywhere ads are shown
  /// so wiring up real subscriptions later never has to touch that call
  /// site logic, only [setSubscriber].
  Future<bool> isSubscriber() async {
    final prefs = await _prefs;
    return prefs.getBool(_kIsSubscriber) ?? false;
  }

  Future<void> setSubscriber(bool value) async {
    final prefs = await _prefs;
    await prefs.setBool(_kIsSubscriber, value);
  }

  /// When an interstitial was last shown — `AdService` uses this to enforce
  /// a cooldown so interstitials never appear more than once every so
  /// often, regardless of how many eligible transition points fire in that
  /// window.
  Future<DateTime?> getLastInterstitialTimestamp() async {
    final prefs = await _prefs;
    final ms = prefs.getInt(_kLastInterstitialTimestamp);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Future<void> setLastInterstitialTimestamp(DateTime time) async {
    final prefs = await _prefs;
    await prefs.setInt(_kLastInterstitialTimestamp, time.millisecondsSinceEpoch);
  }

  /// The calendar date this device first opened the app — stamped once, on
  /// first read, and never changed after. Drives the banner ad delay
  /// (`AdBannerWidget` shows nothing for the first 3 days).
  Future<DateTime> getFirstInstallDate() async {
    final prefs = await _prefs;
    final stored = prefs.getString(_kFirstInstallDate);
    if (stored != null) return DateTime.parse('${stored}T00:00:00');
    final today = _todayISO();
    await prefs.setString(_kFirstInstallDate, today);
    return DateTime.parse('${today}T00:00:00');
  }

  /// Widget themes temporarily unlocked by watching a rewarded ad (see
  /// `WidgetPreviewPage`'s "desbloquear por 24h" option) — themeId ->
  /// expiration instant. Independent of [getUnlockedThemes]'s permanent
  /// purchases; a theme can be in neither, either, or (harmlessly) both.
  Future<Map<String, DateTime>> getTempWidgetUnlocks() async {
    final prefs = await _prefs;
    final raw = prefs.getStringList(_kTempWidgetUnlocks) ?? const [];
    final result = <String, DateTime>{};
    for (final entry in raw) {
      final parts = entry.split('|');
      if (parts.length != 2) continue;
      final ms = int.tryParse(parts[1]);
      if (ms == null) continue;
      result[parts[0]] = DateTime.fromMillisecondsSinceEpoch(ms);
    }
    return result;
  }

  Future<void> setTempWidgetUnlock(String themeId, DateTime expiresAt) async {
    final prefs = await _prefs;
    final current = await getTempWidgetUnlocks();
    current[themeId] = expiresAt;
    await prefs.setStringList(
      _kTempWidgetUnlocks,
      current.entries.map((e) => '${e.key}|${e.value.millisecondsSinceEpoch}').toList(),
    );
  }

  /// [themeId]'s temp-unlock expiration, or `null` if it was never
  /// temp-unlocked — doesn't check whether it's already passed, callers
  /// compare against `DateTime.now()` themselves (see [isThemeUnlocked]).
  Future<DateTime?> getTempUnlockExpiry(String themeId) async {
    final unlocks = await getTempWidgetUnlocks();
    return unlocks[themeId];
  }

  /// True if [themeId] is usable right now — permanently unlocked, or
  /// temp-unlocked and not yet expired. The check every surface (Widget
  /// Store grid, preview, "Añadir widget" picker) should use instead of
  /// reading [getUnlockedThemes] alone.
  Future<bool> isThemeUnlocked(String themeId) async {
    final permanent = await getUnlockedThemes();
    if (permanent.contains(themeId)) return true;
    final tempExpiry = await getTempUnlockExpiry(themeId);
    return tempExpiry != null && tempExpiry.isAfter(DateTime.now());
  }
}
