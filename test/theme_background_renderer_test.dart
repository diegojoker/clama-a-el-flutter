import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:clama_a_el/data/models/verse.dart';
import 'package:clama_a_el/features/widget_store/data/widget_theme_catalog.dart';
import 'package:clama_a_el/features/widget_store/presentation/pages/widget_store_page.dart';
import 'package:clama_a_el/features/widget_store/presentation/widgets/phone_mockup.dart';
import 'package:clama_a_el/features/widget_store/presentation/widgets/theme_background_renderer.dart';
import 'package:clama_a_el/shared/widgets/verse_share_card.dart';

const _homeWidgetChannel = MethodChannel('home_widget');

const _sampleVerse = Verse(
  reference: 'Juan 3:16',
  text: 'Porque de tal manera amó Dios al mundo, que ha dado a su Hijo unigénito.',
  book: 'Juan',
  chapter: 3,
  verse: 16,
);

/// Guards against the exact bug `ThemeBackgroundRenderer` was introduced to
/// fix — a theme rendering as a flat color block (or throwing outright)
/// because a surface forgot to check `previewImageUrl`. Runs every current
/// theme through the two real surfaces the bug hit (the Widget Store grid,
/// and the share card), so a future theme added with incomplete/mismatched
/// data (e.g. an empty `gradient` list, or a typo'd id) fails a test instead
/// of only showing up when someone happens to tap that theme on a device.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // home_widget talks to a real platform channel (used by WidgetStorePage
    // to push the selected theme to the native widget on load) — stub it so
    // that doesn't throw MissingPluginException under flutter test.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      _homeWidgetChannel,
      (call) async => true,
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_homeWidgetChannel, null);
  });

  testWidgets('PhoneMockup renders Transparente without the null-check crash', (tester) async {
    // Regression test for the exact reported crash: "Null check operator
    // used on a null value" when previewing Transparente in the widget
    // mockup, because _kMockupStyles['transparente'] has neither
    // solidColor nor gradientColors set, and phone_mockup.dart used to
    // force-unwrap solidColor unconditionally as its fallback.
    //
    // Not asserted via a plain `takeException() is null` — PhoneMockup has
    // a separate, pre-existing ~1px text overflow under flutter_test's
    // fallback font metrics, present for every theme regardless of this
    // fix, so a strict isNull would be flaky for reasons unrelated to what
    // this test guards against. Asserting on the exception's *type/message*
    // instead keeps this test honest about the one specific failure mode
    // it exists to catch.
    final transparente = kWidgetThemes.firstWhere((t) => t.id == 'transparente');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: Center(child: PhoneMockup(theme: transparente, verse: _sampleVerse))),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));

    final exception = tester.takeException();
    expect(exception, isNot(isA<TypeError>()), reason: 'PhoneMockup crashed on Transparente: $exception');
    if (exception != null) {
      expect(exception.toString(), isNot(contains('Null check operator')));
    }
  });

  testWidgets('Widget Store grid renders every catalog theme without throwing', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: WidgetStorePage()));
    // Bounded pumps, not pumpAndSettle — the grid's preview images are
    // live network fetches that may never resolve under flutter test, and
    // pumpAndSettle would hang waiting on them.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(tester.takeException(), isNull);
    for (final theme in kWidgetThemes) {
      expect(find.text(theme.name), findsWidgets, reason: '"${theme.name}" card missing from the grid');
    }
  });

  for (final theme in kWidgetThemes) {
    testWidgets('ThemeBackgroundRenderer renders "${theme.id}" without throwing', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(
            width: 200,
            height: 200,
            child: ThemeBackgroundRenderer.forTheme(theme),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      expect(tester.takeException(), isNull);
    });

    for (final format in ShareImageFormat.values) {
      testWidgets('VerseShareCard renders "${theme.id}" (${format.name}) without throwing', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Center(
              child: SizedBox(
                width: 300,
                height: 300,
                child: FittedBox(
                  child: VerseShareCard(verse: _sampleVerse, theme: theme, format: format),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));

        expect(tester.takeException(), isNull);
      });
    }
  }
}
