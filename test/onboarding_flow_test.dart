import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:clama_a_el/app.dart';
import 'package:clama_a_el/features/shell/presentation/pages/root_shell.dart';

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
    // Onboarding schedules the daily reminder (notifications default on) as
    // its last step — flutter_local_notifications talks to a real platform
    // channel, so stub it or that call throws MissingPluginException and
    // onboarding never reaches RootShell under flutter test.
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
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_notificationsChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_timezoneChannel, null);
  });

  testWidgets('Onboarding: walking all 7 steps persists name/mood/tradition and lands on Home',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting('es');
    await tester.pumpWidget(const ClamaAElApp());
    await _settle(tester);

    // Step 1: Bienvenida.
    expect(find.text('Clama a Él'), findsOneWidget);
    await tester.tap(find.text('COMENZAR MI CAMINO →'));
    await _settle(tester);

    // Step 2: Nombre.
    expect(find.text('¿Cómo te llamas?'), findsOneWidget);
    final nextButtonFinder = find.text('SIGUIENTE →');
    expect(tester.widget<ElevatedButton>(find.ancestor(of: nextButtonFinder, matching: find.byType(ElevatedButton))).onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'Diego');
    await _settle(tester);
    await tester.tap(find.text('SIGUIENTE →'));
    await _settle(tester);

    // Step 3: Mood — greeting uses the name just entered.
    expect(find.text('¿Cómo te encuentras hoy, Diego?'), findsOneWidget);
    await tester.tap(find.text('Agradecido'));
    await _settle(tester);
    await tester.tap(find.text('SIGUIENTE →'));
    await _settle(tester);

    // Step 4: Tradición.
    expect(find.text('¿Cómo describes tu fe?'), findsOneWidget);
    await tester.tap(find.text('Evangélico'));
    await _settle(tester);
    await tester.tap(find.text('SIGUIENTE →'));
    await _settle(tester);

    // Step 5: Gracias explanation.
    expect(find.text('Las gracias son tus monedas'), findsOneWidget);
    await tester.tap(find.text('ENTENDIDO →'));
    await _settle(tester);

    // Step 6: Widget preview — skip via "Hacer después" to reach the Gift step.
    expect(find.text('Lleva la Palabra contigo'), findsOneWidget);
    await tester.tap(find.text('Hacer después'));
    await _settle(tester);

    // Step 7: Gift — shows the welcome balance and finishes onboarding.
    expect(find.text('¡Diego, te regalamos'), findsOneWidget);
    expect(find.text('30'), findsOneWidget);
    await tester.tap(find.text('COMENZAR MI CAMINO ✨'));
    await _settle(tester, 10);

    expect(find.byType(RootShell), findsOneWidget);
    expect(find.textContaining(', Diego'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('vdd:onboarded'), isTrue);
    expect(prefs.getString('vdd:user_name'), 'Diego');
    expect(prefs.getString('vdd:current_mood'), 'Agradecido');
    expect(prefs.getString('vdd:tradition'), 'evangelico');
    expect(prefs.getInt('vdd:gracias_balance'), 30);

    await _teardown(tester);
  });
}
