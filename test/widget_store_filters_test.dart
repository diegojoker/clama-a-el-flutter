import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:clama_a_el/features/widget_store/data/widget_theme_catalog.dart';
import 'package:clama_a_el/features/widget_store/models/widget_theme.dart';
import 'package:clama_a_el/features/widget_store/presentation/pages/widget_store_page.dart';

const _homeWidgetChannel = MethodChannel('home_widget');

/// Covers the new data-driven catalog filters on the Widget Store: category
/// chips, and the "Sazonales"/"Conquistas" sections staying hidden while the
/// catalog has no seasonal or achievement-locked entries yet.
///
/// Deliberately a single `testWidgets` rather than several — the grid's
/// theme preview cards each kick off a real (mocked-to-400) `Image.network`
/// fetch, and running more than one full `WidgetStorePage` pump per test
/// *file* left a later test hanging indefinitely waiting on that mocked
/// response, seemingly regardless of which specific test ran second. One
/// pumped instance, exercised sequentially, sidesteps that entirely and
/// still covers the same behavior.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      _homeWidgetChannel,
      (call) async => true,
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_homeWidgetChannel, null);
  });

  // "Acuarela" is both a category label and an existing theme name, so chip
  // lookups must be scoped to the chips row (not a bare find.text) to avoid
  // colliding with the theme's own grid card.
  Finder chipRow() => find.byKey(const Key('widget_store_category_chips'));
  Finder chip(String label) => find.descendant(of: chipRow(), matching: find.text(label));

  testWidgets('Category chips filter the grid, and empty Sazonales/Conquistas sections stay hidden', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: WidgetStorePage()));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    // All chips render, "Todos" selected by default.
    expect(chip('Todos'), findsOneWidget);
    for (final category in WidgetThemeCategory.values) {
      expect(chip(category.label), findsOneWidget, reason: 'Missing chip for ${category.label}');
    }
    expect(find.byKey(const Key('widget_store_grid')), findsOneWidget);
    expect(tester.takeException(), isNull);

    // None of the 10 existing themes belong to a collection yet, so
    // selecting any specific category empties the grid and shows the
    // "coming soon" placeholder instead of a blank area.
    await tester.tap(chip('Clásica'));
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Próximamente más temas en esta colección.'), findsOneWidget);
    expect(find.byKey(const Key('widget_store_grid')), findsNothing);
    expect(tester.takeException(), isNull);

    // Switching back to "Todos" restores the full grid.
    await tester.tap(chip('Todos'));
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const Key('widget_store_grid')), findsOneWidget);
    for (final theme in kWidgetThemes) {
      expect(find.text(theme.name), findsWidgets, reason: '"${theme.name}" missing after returning to Todos');
    }

    // Guards the "hide empty sections" behavior itself — once Diego adds a
    // real seasonal or achievement theme to the catalog, one of these
    // should start failing, which is the point: it forces this test to be
    // updated alongside the catalog rather than silently going stale.
    expect(find.byKey(const Key('widget_store_seasonal_section')), findsNothing);
    expect(find.byKey(const Key('widget_store_achievement_section')), findsNothing);
    expect(find.byKey(const Key('widget_store_seasonal_grid')), findsNothing);
    expect(find.byKey(const Key('widget_store_achievement_grid')), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 400));
  });
}
