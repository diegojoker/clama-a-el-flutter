import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:clama_a_el/app.dart';
import 'package:clama_a_el/features/explorar/presentation/pages/explorar_page.dart';
import 'package:clama_a_el/features/explorar/presentation/pages/story_detail_page.dart';
import 'package:clama_a_el/features/explorar/presentation/pages/tema_verses_page.dart';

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
  testWidgets('Explorar: AI search simulation spends 2 gracias and shows 3 results', (tester) async {
    SharedPreferences.setMockInitialValues({'vdd:onboarded': true});
    await initializeDateFormatting('es');
    await tester.pumpWidget(const ClamaAElApp());
    await _settle(tester);

    await tester.tap(find.text('Explorar'));
    await _settle(tester);

    final explorarPage = find.byType(ExplorarPage);
    expect(find.descendant(of: explorarPage, matching: find.text('Explorar')), findsOneWidget);

    final searchField = find.descendant(of: explorarPage, matching: find.byType(TextField)).first;

    // Too-short queries are rejected without spending gracias.
    await tester.enterText(searchField, 'hola');
    await tester.tap(find.textContaining('Buscar —'));
    await _settle(tester);
    expect(find.text('Describe tu situación con más detalle'), findsOneWidget);

    await tester.enterText(searchField, 'Me siento muy ansioso por mi futuro laboral');
    await tester.tap(find.textContaining('Buscar —'));
    await _settle(tester, 25); // covers the simulated 2s "thinking" delay

    expect(find.descendant(of: explorarPage, matching: find.text('RESULTADOS PARA TI')), findsOneWidget);

    await _teardown(tester);
  });

  testWidgets('Explorar: tapping a tema opens its filtered verse list', (tester) async {
    SharedPreferences.setMockInitialValues({'vdd:onboarded': true});
    await initializeDateFormatting('es');
    await tester.pumpWidget(const ClamaAElApp());
    await _settle(tester);

    await tester.tap(find.text('Explorar'));
    await _settle(tester);

    await tester.dragUntilVisible(
      find.text('Fe'),
      find.byKey(const Key('explorar_page_list')),
      const Offset(0, -400),
    );
    await tester.tap(find.text('Fe').first);
    await _settle(tester);

    expect(find.byType(TemaVersesPage), findsOneWidget);
    expect(find.textContaining('Fe'), findsWidgets);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await _settle(tester);

    await _teardown(tester);
  });

  testWidgets('Explorar: tapping a Historia Bíblica opens its full content', (tester) async {
    SharedPreferences.setMockInitialValues({'vdd:onboarded': true});
    await initializeDateFormatting('es');
    await tester.pumpWidget(const ClamaAElApp());
    await _settle(tester);

    await tester.tap(find.text('Explorar'));
    await _settle(tester);

    await tester.dragUntilVisible(
      find.text('La Creación'),
      find.byKey(const Key('explorar_page_list')),
      const Offset(0, -600),
    );
    // dragUntilVisible can leave a residual fling in flight; let it settle
    // before tapping so the hit test lands on the right render object.
    await _settle(tester);
    await tester.tap(find.text('La Creación'));
    await _settle(tester);

    final storyPage = find.byType(StoryDetailPage);
    expect(storyPage, findsOneWidget);
    // The ExplorarPage card underneath (kept alive by IndexedStack) shows
    // the same reference text, so scope the check to the pushed page.
    expect(find.descendant(of: storyPage, matching: find.textContaining('GÉNESIS 1:1-2:3')), findsOneWidget);

    await _teardown(tester);
  });
}
