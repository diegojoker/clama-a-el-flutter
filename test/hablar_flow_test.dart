import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:clama_a_el/app.dart';
import 'package:clama_a_el/features/hablar/presentation/pages/hablar_page.dart';
import 'package:clama_a_el/shared/widgets/mood_chip.dart';

Future<void> _settle(WidgetTester tester, [int ticks = 5]) async {
  for (var i = 0; i < ticks; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('BottomNav switches tabs, and sending on Hablar spends 3 gracias', (tester) async {
    SharedPreferences.setMockInitialValues({'vdd:onboarded': true});
    await initializeDateFormatting('es');
    await tester.pumpWidget(const ClamaAElApp());
    await _settle(tester);

    // Starting balance is 30, shown on Home's header.
    expect(find.text('30'), findsOneWidget);

    // Bottom nav has all 6 tabs; tapping Widgets pushes WidgetStorePage
    // instead of switching the IndexedStack tab (see kWidgetsTabIndex).
    expect(find.text('Hoy'), findsOneWidget);
    expect(find.text('Explorar'), findsOneWidget);
    expect(find.text('Gracias'), findsOneWidget);
    expect(find.text('Mural'), findsOneWidget);
    expect(find.text('Widgets'), findsOneWidget);
    expect(find.text('Ajustes'), findsOneWidget);

    await tester.tap(find.text('Widgets'));
    await _settle(tester);
    expect(find.text('Mis Widgets'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await _settle(tester, 10); // let the pop transition finish before hit-testing Home again

    // Open Hablar via the conversation card's send button.
    await tester.tap(find.byIcon(Icons.send));
    await _settle(tester);
    expect(find.text('Hablar con tu guía'), findsOneWidget);

    // RootShell's IndexedStack keeps the Home tab (and its own TextField/
    // MoodChip) mounted underneath, so scope finders to HablarPage's subtree.
    final hablarPage = find.byType(HablarPage);
    final hablarTextField = find.descendant(of: hablarPage, matching: find.byType(TextField));

    await tester.enterText(hablarTextField, 'Necesito paz hoy.');

    // Mood selection now opens a bottom sheet (rendered in the Overlay, not
    // a descendant of HablarPage) via the composer's MoodChip.
    await tester.tap(find.descendant(of: hablarPage, matching: find.byType(MoodChip)));
    await _settle(tester);
    await tester.tap(find.text('Ansioso'));
    await _settle(tester);

    final sendButtonFinder = find.byKey(const Key('hablar_send_button'));
    await tester.ensureVisible(sendButtonFinder);
    await _settle(tester);

    expect(tester.widget<ElevatedButton>(sendButtonFinder).onPressed, isNotNull);

    await tester.tap(sendButtonFinder);
    await _settle(tester, 10);

    // Balance on Hablar's header drops from 30 to 27 (3 gracias spent).
    expect(find.text('27'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await _settle(tester, 10); // let the pop transition finish and Hablar unmount

    // Home reloads and reflects the new balance too.
    expect(find.text('27'), findsOneWidget);
  });
}
