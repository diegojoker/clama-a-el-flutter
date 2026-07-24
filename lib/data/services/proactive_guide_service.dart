import '../../core/constants/proactive_messages.dart';
import 'app_storage_service.dart';
import 'notification_service.dart';

const _kNegativeMoods = {'Triste', 'Ansioso'};

/// Fase 1 of the proactive guide: no Anthropic calls, no server — just local
/// heuristics over what's already in SharedPreferences, evaluated
/// periodically by a `workmanager` background task (see `main.dart`) and
/// exposed here so the debug "Forzar gatillo" buttons in Ajustes can trigger
/// each path on demand too.
///
/// Evaluation order per run:
/// 1. "Engaged today" gate — if the app was already opened today, nothing
///    fires at all, for anyone.
/// 2. Once-a-day cap (unless [evaluateAndTrigger] is called with
///    `bypassDailyLimit: true`).
/// 3. Ausencia (any tier that matches) > mood negativo recurrente > cambio
///    de mood — only the highest-priority match fires.
class ProactiveGuideService {
  final _storage = AppStorageService();
  final _notifications = NotificationService();

  // Cycles 1→2→3→4→1... across taps of the debug "Forzar gatillo: Ausencia"
  // button, so a real device can be used to preview every tier without
  // adding more buttons. Static so it survives Ajustes being rebuilt.
  static int _debugAusenciaTierCursor = 0;

  Future<void> evaluateAndTrigger({bool bypassDailyLimit = false}) async {
    if (await _isEngagedToday()) return;

    if (!bypassDailyLimit) {
      final today = _todayISO();
      final lastFired = await _storage.getLastProactiveDate();
      if (lastFired == today) return;
    }

    final ausencia = await _checkAusencia();
    if (ausencia != null) {
      await _fire(ausencia);
      return;
    }

    final moodNegativo = await _checkMoodNegativoRecurrente();
    if (moodNegativo != null) {
      await _fire(moodNegativo);
      return;
    }

    final moodChange = await _checkMoodChange();
    if (moodChange != null) {
      await _fire(moodChange);
    }
  }

  /// True when `vdd:last_open_timestamp` falls on today's calendar date —
  /// someone already active today shouldn't get a proactive nudge on top of
  /// that, regardless of which trigger would otherwise match.
  Future<bool> _isEngagedToday() async {
    final lastOpen = await _storage.getLastOpenTimestamp();
    if (lastOpen == null) return false;
    return _todayISO(lastOpen) == _todayISO();
  }

  /// Tier by days since the last open:
  /// - 2 días: tier 1 (toque ligero)
  /// - 3-4 días: tier 2 (más personal)
  /// - 5-6 días: tier 3 (invitación cálida)
  /// - 7+ días: tier 4, but only on day 7 and then every 5 days after
  ///   (12, 17, 22...) — never a daily nudge once someone's truly gone quiet.
  Future<String?> _checkAusencia() async {
    final lastOpen = await _storage.getLastOpenTimestamp();
    if (lastOpen == null) return null;
    final daysSince = DateTime.now().difference(lastOpen).inDays;

    if (daysSince == 2) return pickAusenciaMessage(1);
    if (daysSince == 3 || daysSince == 4) return pickAusenciaMessage(2);
    if (daysSince == 5 || daysSince == 6) return pickAusenciaMessage(3);
    if (daysSince >= 7 && (daysSince - 7) % 5 == 0) return pickAusenciaMessage(4);
    return null;
  }

  Future<String?> _checkMoodNegativoRecurrente() async {
    final history = await _storage.getMoodHistory();
    if (history.length < 3) return null;
    final byDate = {for (final e in history) e.date: e.mood};

    for (var i = 0; i < 3; i++) {
      final day = _todayISO(DateTime.now().subtract(Duration(days: i)));
      final mood = byDate[day];
      if (mood == null || !_kNegativeMoods.contains(mood)) return null;
    }
    return pickMoodNegativoMessage();
  }

  Future<String?> _checkMoodChange() async {
    final currentMood = await _storage.getCurrentMood();
    if (currentMood == null) return null;
    final lastChecked = await _storage.getLastCheckedMoodForProactive();
    await _storage.setLastCheckedMoodForProactive(currentMood);
    if (lastChecked == null || lastChecked == currentMood) return null;
    return pickMoodChangeMessage(currentMood);
  }

  Future<void> _fire(String message) async {
    await _storage.setPendingProactiveMessage(message);
    await _storage.setLastProactiveDate(_todayISO());
    await _notifications.showProactiveNotification(message);
  }

  // --- Debug-only: force one specific trigger, ignoring its own condition,
  // the "engaged today" gate, and the once-a-day limit, so Ajustes' "Forzar
  // gatillo" buttons give an instant, repeatable result on a real device. ---

  /// Fires an ausencia message, cycling through tiers 1→2→3→4 on each call.
  /// Returns the tier that fired, so the caller can show it in a snackbar.
  Future<int> forceAusencia() async {
    _debugAusenciaTierCursor = (_debugAusenciaTierCursor % 4) + 1;
    await _fire(pickAusenciaMessage(_debugAusenciaTierCursor));
    return _debugAusenciaTierCursor;
  }

  Future<void> forceMoodNegativo() => _fire(pickMoodNegativoMessage());

  Future<void> forceMoodChange() async {
    final mood = await _storage.getCurrentMood() ?? 'En paz';
    await _fire(pickMoodChangeMessage(mood));
  }

  String _todayISO([DateTime? date]) {
    final d = date ?? DateTime.now();
    return '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }
}
