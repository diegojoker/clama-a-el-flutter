import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:clama_a_el/app.dart';
import 'package:clama_a_el/features/mural/presentation/pages/mural_page.dart';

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

void main() {
  testWidgets('Mural: seeded posts show, reacting and praying reward gracias once', (tester) async {
    SharedPreferences.setMockInitialValues({'vdd:onboarded': true});
    await initializeDateFormatting('es');
    await tester.pumpWidget(const ClamaAElApp());
    await _settle(tester);

    await tester.tap(find.text('Mural'));
    await _settle(tester);

    final muralPage = find.byType(MuralPage);
    expect(find.descendant(of: muralPage, matching: find.text('Mural de Oración')), findsOneWidget);

    // 30 seed posts are present (see kSeedPrayerRequests); the feed list is
    // lazily built and sorted newest-first, so scroll to bring later ones
    // into view. "Ana M." (Salud, posted 2h ago) sorts to the very top;
    // "Elena W." (Otro, posted 11 days ago) is near the bottom.
    final feedList = find.byKey(const Key('mural_feed_list'));
    expect(find.descendant(of: muralPage, matching: find.text('Ana M.')), findsOneWidget);
    await tester.dragUntilVisible(
      find.descendant(of: muralPage, matching: find.text('Elena W.')),
      feedList,
      const Offset(0, -300),
    );
    expect(find.descendant(of: muralPage, matching: find.text('Elena W.')), findsOneWidget);
    // Several petitions are anonymous by design — more than one is expected.
    expect(find.descendant(of: muralPage, matching: find.text('Anónimo')), findsWidgets);
    await tester.dragUntilVisible(
      find.descendant(of: muralPage, matching: find.text('Ana M.')),
      feedList,
      const Offset(0, 300),
    );

    // Starting balance is 30 (shown in the Mural header too).
    expect(find.descendant(of: muralPage, matching: find.text('30')), findsOneWidget);

    // Filter to "Salud" leaves only the 6 Salud petitions — Ana M. is one of
    // them, Elena W. (Otro) is not (the filter chip is the first "Salud"
    // text in the tree; the second is a post's own category tag).
    await tester.tap(find.descendant(of: muralPage, matching: find.text('Salud')).first);
    await _settle(tester);
    expect(find.descendant(of: muralPage, matching: find.text('Ana M.')), findsOneWidget);
    expect(find.descendant(of: muralPage, matching: find.text('Elena W.')), findsNothing);

    await tester.tap(find.descendant(of: muralPage, matching: find.text('Todas')));
    await _settle(tester);

    // Praying for a petition generates a prayer (falls back to a static one
    // since no ANTHROPIC_API_KEY is configured in tests), shows it in a
    // dialog, and only awards +1 gracia once the dialog is confirmed. Seed
    // posts pray exactly like real ones — no special-casing.
    final prayButton = find.widgetWithText(ElevatedButton, 'Orar por esta persona +1 gracia').first;
    await tester.ensureVisible(prayButton);
    await tester.tap(prayButton);
    await _settle(tester, 10);

    expect(find.text('Tu oración'), findsOneWidget);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Amén 🙏'));
    await _settle(tester, 10);

    expect(find.descendant(of: muralPage, matching: find.text('31')), findsOneWidget);
    expect(find.textContaining('Ya oraste 🙏'), findsOneWidget);

    await _teardown(tester);
  });

  testWidgets('Mural: publishing a new petition adds it to the feed', (tester) async {
    SharedPreferences.setMockInitialValues({'vdd:onboarded': true});
    await initializeDateFormatting('es');
    await tester.pumpWidget(const ClamaAElApp());
    await _settle(tester);

    await tester.tap(find.text('Mural'));
    await _settle(tester);

    await tester.tap(find.byKey(const Key('mural_new_petition_fab')));
    await _settle(tester);

    expect(find.text('Nueva petición'), findsOneWidget);
    final sheet = find.byKey(const Key('new_petition_sheet'));

    await tester.tap(find.descendant(of: sheet, matching: find.text('Con nombre')));
    await tester.tap(find.descendant(of: sheet, matching: find.text('Fe')));
    await tester.enterText(find.descendant(of: sheet, matching: find.byType(TextField)), 'Pido fortaleza para este examen.');
    await _settle(tester);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Publicar petición'));
    await _settle(tester, 10);

    expect(find.text('Pido fortaleza para este examen.'), findsOneWidget);

    await _teardown(tester);
  });
}
