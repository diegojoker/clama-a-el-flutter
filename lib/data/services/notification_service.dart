import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../../core/navigation/app_navigator.dart';
import '../../features/hablar/presentation/pages/hablar_page.dart';

const _kDailyReminderNotificationId = 0;
const _kDailyReminderChannelId = 'daily_reminder';
const _kDailyReminderChannelName = 'Recordatorio diario';

const _kProactiveNotificationId = 1;
const _kProactiveChannelId = 'proactive_guide';
const _kProactiveChannelName = 'Guía proactiva';

/// Payload tag identifying a proactive-guide notification, so a tap can be
/// told apart from the daily reminder and routed straight to Hablar.
const _kProactivePayload = 'proactive_guide';

const Map<String, String> _kMoodReminderBodies = {
  'Ansioso': 'Respira. Hay una palabra de paz esperándote hoy 🙏',
  'Triste': 'No estás solo. Tu guía tiene algo especial para ti hoy',
  'Frustrado': 'Un momento de calma puede cambiar tu día. Ábrelo aquí',
  'Agradecido': '¡Qué hermoso día para celebrar con Dios! Te esperamos',
  'En paz': 'Nutre esa paz que sientes. Hay sabiduría para ti hoy',
  'Con fe': 'Tu fe mueve montañas. Sigue adelante con esta palabra',
  'Solo': 'Alguien está pensando en ti hoy. Entra y descúbrelo',
  'Confundido': 'Cuando no sabes el camino, la Palabra te guía. Ábrela',
  'Sin fuerzas': 'Dios renueva las fuerzas. Hay algo especial para ti',
};

const _kDefaultReminderBody = 'Tu momento con Dios te está esperando hoy 🙏';

/// Schedules the daily reminder (Ajustes) and one-off proactive-guide
/// notifications (see `ProactiveGuideService`). Content for the daily
/// reminder is generated at schedule-time from the user's current mood — it
/// is not regenerated live at delivery time.
class NotificationService {
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();

  /// False if plugin initialization itself failed — e.g. no platform
  /// embedding registered the native side at all (always true under
  /// `flutter test`, occasionally true on a real device for some OEM
  /// reason). Every scheduling method below no-ops instead of throwing in
  /// that case, so a notification-plugin hiccup can never block an
  /// unrelated flow like finishing onboarding or toggling a Ajustes switch
  /// that happens to (re)schedule the reminder as a side effect.
  bool _available = true;

  /// Memoizes the in-flight (or completed) initialization so concurrent
  /// callers — e.g. `AppGate`'s post-frame `handleLaunchFromNotification()`
  /// racing `SettingsPage`'s `scheduleDaily()`, both firing at app start —
  /// all await the *same* attempt instead of each seeing a not-yet-updated
  /// `_available` and slipping past the guard while init is still running.
  Future<void>? _initFuture;

  Future<void> _ensureInitialized() => _initFuture ??= _doInitialize();

  Future<void> _doInitialize() async {
    tz.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // Falls back to whatever the timezone package defaults to (UTC).
    }

    try {
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      await _plugin.initialize(
        const InitializationSettings(android: androidSettings, iOS: iosSettings),
        onDidReceiveNotificationResponse: _handleNotificationTap,
      );
      await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      await _plugin
          .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    } catch (e) {
      _available = false;
      debugPrint('[NotificationService] initialize failed, notifications disabled this session: $e');
    }
  }

  static void _handleNotificationTap(NotificationResponse response) {
    if (response.payload == _kProactivePayload) {
      _openHablar();
    }
  }

  static void _openHablar() {
    rootNavigatorKey.currentState?.push(
      MaterialPageRoute(builder: (_) => const HablarPage()),
    );
  }

  /// Call once at startup (after the first frame, so `rootNavigatorKey` has
  /// a mounted [NavigatorState]) to handle a cold start caused by tapping a
  /// proactive notification — [_handleNotificationTap] only fires for taps
  /// while the app is already running. Returns `true` iff this cold start
  /// was in fact caused by tapping a proactive notification — `AppGate`
  /// uses that to suppress the App Open ad for exactly this launch, so it
  /// never undercuts the emotional moment the notification was building.
  /// Deliberately the single call site for `getNotificationAppLaunchDetails()`
  /// in the app: some platforms only report it accurately once per process,
  /// so a second independent query elsewhere could see stale/empty data.
  Future<bool> handleLaunchFromNotification() async {
    await _ensureInitialized();
    if (!_available) return false;
    final details = await _plugin.getNotificationAppLaunchDetails();
    final launchedFromProactiveNotification = details?.didNotificationLaunchApp == true &&
        details?.notificationResponse?.payload == _kProactivePayload;
    if (launchedFromProactiveNotification) {
      _openHablar();
    }
    return launchedFromProactiveNotification;
  }

  static String bodyForMood(String? mood) {
    if (mood == null) return _kDefaultReminderBody;
    return _kMoodReminderBodies[mood] ?? _kDefaultReminderBody;
  }

  Future<void> scheduleDaily(TimeOfDay time, {String? mood}) async {
    await _ensureInitialized();
    if (!_available) return;
    await _plugin.zonedSchedule(
      _kDailyReminderNotificationId,
      'Clama a Él',
      bodyForMood(mood),
      _nextInstanceOf(time),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _kDailyReminderChannelId,
          _kDailyReminderChannelName,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancelAll() async {
    await _ensureInitialized();
    if (!_available) return;
    await _plugin.cancel(_kDailyReminderNotificationId);
  }

  /// Fires an immediate proactive-guide notification. Tapping it (foreground
  /// or cold start) opens Hablar directly — the actual message text is read
  /// from `vdd:pending_proactive_message` by `HablarPage`, not from this
  /// notification's body, which is only ever a short preview.
  Future<void> showProactiveNotification(String message) async {
    await _ensureInitialized();
    if (!_available) return;
    final preview = message.length > 100 ? '${message.substring(0, 100)}…' : message;
    await _plugin.show(
      _kProactiveNotificationId,
      'Tu compañero espiritual',
      preview,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _kProactiveChannelId,
          _kProactiveChannelName,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: _kProactivePayload,
    );
  }

  tz.TZDateTime _nextInstanceOf(TimeOfDay time) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, time.hour, time.minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
