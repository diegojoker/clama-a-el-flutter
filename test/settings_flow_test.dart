import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:clama_a_el/app.dart';
import 'package:clama_a_el/core/theme/app_theme_mode.dart';
import 'package:clama_a_el/core/theme/theme_controller.dart';
import 'package:clama_a_el/features/ajustes/presentation/pages/settings_page.dart';

const _shareChannel = MethodChannel('dev.fluttercommunity.plus/share');
const _notificationsChannel = MethodChannel('dexterous.com/flutter/local_notifications');
const _timezoneChannel = MethodChannel('flutter_timezone');

Future<void> _settle(WidgetTester tester, [int ticks = 5]) async {
  for (var i = 0; i < ticks; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _teardown(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  setUp(() {
    // share_plus talks to a real platform channel; stub it so "Comparte con
    // amigos" doesn't throw MissingPluginException under flutter test.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      _shareChannel,
      (call) async => 'dev.fluttercommunity.plus/share/unavailable',
    );
    // Notifications default to enabled, so Ajustes schedules the daily
    // reminder as soon as it loads — stub flutter_local_notifications' real
    // platform channel so that doesn't throw MissingPluginException.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      _notificationsChannel,
      (call) async => true,
    );
    // scheduleDaily also resolves the device's timezone before scheduling —
    // stub that channel too, or it stays unset and zonedSchedule throws.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      _timezoneChannel,
      (call) async => 'UTC',
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_shareChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_notificationsChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_timezoneChannel, null);
    // ThemeController is a process-wide singleton; reset it so theme choices
    // made in one test don't leak into the next.
    ThemeController.instance.value = AppThemeMode.light;
  });

  testWidgets('Ajustes: notifications, translation, theme and community actions persist', (tester) async {
    SharedPreferences.setMockInitialValues({'vdd:onboarded': true});
    await initializeDateFormatting('es');
    await tester.pumpWidget(const ClamaAElApp());
    await _settle(tester);

    await tester.tap(find.text('Ajustes'));
    await _settle(tester);

    var settingsPage = find.byType(SettingsPage);
    expect(find.descendant(of: settingsPage, matching: find.text('Ajustes')), findsOneWidget);

    // Notifications default to enabled; the time row shows from the start,
    // even though the default is only a fallback and nothing's been
    // persisted yet.
    expect(find.text('Hora del recordatorio'), findsOneWidget);
    expect(find.text('08:00'), findsOneWidget);
    var prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('vdd:notification_enabled'), isNull);

    // Toggling off hides the time row and persists the change.
    await tester.tap(find.text('Recordatorio diario'));
    await _settle(tester);
    expect(find.text('Hora del recordatorio'), findsNothing);
    prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('vdd:notification_enabled'), isFalse);

    // The Mural activity toggle is a separate, independently-persisted
    // switch that also defaults to enabled, so tapping it turns it off.
    expect(prefs.getBool('vdd:mural_notifications_enabled'), isNull);
    await tester.tap(find.text('Actividad en el Mural'));
    await _settle(tester);
    prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('vdd:mural_notifications_enabled'), isFalse);
    expect(prefs.getBool('vdd:notification_enabled'), isFalse); // untouched by the Mural toggle

    // Bible translation selection persists. The extra Mural-notifications
    // toggle pushed this below the fold, so scroll first.
    final settingsListInitial = find.byKey(const Key('settings_page_list'));
    await tester.dragUntilVisible(find.text('Nueva Versión Internacional'), settingsListInitial, const Offset(0, -300));
    await _settle(tester);
    await tester.tap(find.text('Nueva Versión Internacional'));
    await _settle(tester);
    prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('vdd:bible_translation'), 'NVI');

    // Switching theme re-themes the app (background token flips to the dark
    // palette) and persists the choice. "Oscuro" is below the fold.
    final settingsList = find.byKey(const Key('settings_page_list'));
    expect(ThemeController.instance.value, AppThemeMode.light);
    await tester.dragUntilVisible(find.text('Oscuro'), settingsList, const Offset(0, -300));
    await _settle(tester);
    await tester.tap(find.text('Oscuro'));
    await _settle(tester, 10); // MaterialApp remounts on a new Key

    expect(ThemeController.instance.value, AppThemeMode.dark);
    prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('vdd:theme'), 'dark');

    // Community actions — remounting reset scroll position, so scroll again.
    final settingsListAfterRemount = find.byKey(const Key('settings_page_list'));
    await tester.dragUntilVisible(find.text('Valora la app'), settingsListAfterRemount, const Offset(0, -400));
    await _settle(tester);
    await tester.tap(find.text('Valora la app'));
    await _settle(tester);
    expect(find.textContaining('Gracias por tu apoyo'), findsOneWidget);

    await tester.tap(find.text('Comparte con amigos'));
    await _settle(tester, 10);
    expect(find.textContaining('Ganaste 10 gracias'), findsOneWidget);
    prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('vdd:gracias_balance'), 40); // 30 seed + 10 for sharing
    expect(find.textContaining('Compartido'), findsOneWidget);

    await _teardown(tester);
  });
}
