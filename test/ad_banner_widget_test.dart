import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:clama_a_el/shared/widgets/ad_banner_widget.dart';

/// Covers the banner's retention-grace-period gate — no real ad ever loads
/// under `flutter test` (no AdMob platform channel), so these only check
/// that the widget reserves zero space when ineligible, which is fully
/// decided before any ad load is even attempted.
void main() {
  Future<void> pumpBanner(WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: AdBannerWidget())));
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('Reserves no space on install day (day 1)', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await pumpBanner(tester);

    final box = tester.widget<SizedBox>(find.byKey(const Key('ad_banner_widget_box')));
    expect(box.height, isNot(kAdBannerHeight));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Reserves no space 2 days after install (still within the grace period)', (tester) async {
    final twoDaysAgo = DateTime.now().subtract(const Duration(days: 2));
    final iso = '${twoDaysAgo.year.toString().padLeft(4, '0')}-'
        '${twoDaysAgo.month.toString().padLeft(2, '0')}-'
        '${twoDaysAgo.day.toString().padLeft(2, '0')}';
    SharedPreferences.setMockInitialValues({'vdd:first_install_date': iso});
    await pumpBanner(tester);

    final box = tester.widget<SizedBox>(find.byKey(const Key('ad_banner_widget_box')));
    expect(box.height, isNot(kAdBannerHeight));
  });

  testWidgets('Reserves the fixed footer height from day 4 onward', (tester) async {
    final fourDaysAgo = DateTime.now().subtract(const Duration(days: 4));
    final iso = '${fourDaysAgo.year.toString().padLeft(4, '0')}-'
        '${fourDaysAgo.month.toString().padLeft(2, '0')}-'
        '${fourDaysAgo.day.toString().padLeft(2, '0')}';
    SharedPreferences.setMockInitialValues({'vdd:first_install_date': iso});
    await pumpBanner(tester);

    final box = tester.widget<SizedBox>(find.byKey(const Key('ad_banner_widget_box')));
    expect(box.height, kAdBannerHeight);
  });

  testWidgets('Reserves no space for a subscriber even on day 4+', (tester) async {
    final fourDaysAgo = DateTime.now().subtract(const Duration(days: 4));
    final iso = '${fourDaysAgo.year.toString().padLeft(4, '0')}-'
        '${fourDaysAgo.month.toString().padLeft(2, '0')}-'
        '${fourDaysAgo.day.toString().padLeft(2, '0')}';
    SharedPreferences.setMockInitialValues({
      'vdd:first_install_date': iso,
      'vdd:is_subscriber': true,
    });
    await pumpBanner(tester);

    final box = tester.widget<SizedBox>(find.byKey(const Key('ad_banner_widget_box')));
    expect(box.height, isNot(kAdBannerHeight));
  });
}
