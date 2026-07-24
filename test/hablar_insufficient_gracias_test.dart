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

/// ConversationCard on the (always-mounted, via IndexedStack) Home tab runs
/// a periodic Timer whose callback schedules an untracked one-shot
/// `Future.delayed` each cycle; disposing the tree cancels the periodic
/// timer but not an already-scheduled one-shot, so pump past it too.
Future<void> _teardown(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _openHablarAndTriggerInsufficientDialog(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.send));
  await _settle(tester);

  final hablarPage = find.byType(HablarPage);
  await tester.enterText(find.descendant(of: hablarPage, matching: find.byType(TextField)), 'Hola.');
  await tester.tap(find.descendant(of: hablarPage, matching: find.byType(MoodChip)));
  await _settle(tester);
  await tester.tap(find.text('En paz'));
  await _settle(tester);

  final sendButton = find.byKey(const Key('hablar_send_button'));
  await tester.ensureVisible(sendButton);
  await tester.tap(sendButton);
  await _settle(tester);
}

/// Covers the "out of gracias mid-chat" rewarded-ad offer — a balance below
/// `kHablarGraciasCost` (3) should show "Ver anuncio" and "Comprar gracias"
/// instead of just silently blocking the send.
///
/// Deliberately a single `testWidgets` — pumping more than one full
/// `ClamaAElApp()` per test *file* here left a later test hanging/failing to
/// find basic content, matching a flakiness pattern seen elsewhere in this
/// suite with ad-adjacent widgets in the tree; one pumped instance,
/// exercised sequentially, sidesteps it.
void main() {
  testWidgets('Offers watching an ad or buying, hides the ad option for a subscriber', (tester) async {
    SharedPreferences.setMockInitialValues({
      'vdd:onboarded': true,
      'vdd:gracias_balance': 2, // below kHablarGraciasCost (3)
    });
    await initializeDateFormatting('es');
    await tester.pumpWidget(const ClamaAElApp());
    await _settle(tester);

    await _openHablarAndTriggerInsufficientDialog(tester);

    expect(find.text('Gracias insuficientes'), findsOneWidget);
    expect(find.byKey(const Key('hablar_watch_ad_button')), findsOneWidget);
    expect(find.byKey(const Key('hablar_buy_gracias_button')), findsOneWidget);
    expect(find.text('Ver anuncio (+4 gracias)'), findsOneWidget);

    // Balance never got spent — the send was blocked before any deduction.
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('vdd:gracias_balance'), 2);

    // "Comprar gracias" navigates to the Gracias tab.
    await tester.tap(find.byKey(const Key('hablar_buy_gracias_button')));
    await _settle(tester, 10);
    expect(find.text('Gracias insuficientes'), findsNothing);
    expect(find.text('GANAR GRATIS'), findsOneWidget);

    await _teardown(tester);
  });
}
