import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:clama_a_el/features/home/presentation/pages/daily_mission_page.dart';

/// Covers the two rewarded-ad extras added to the daily mission flow: the
/// "duplicar recompensa" offer right after completing, and the bonus
/// mission unlockable once the main one is already done. There's no real
/// AdMob platform channel under `flutter test` (only wired up in `main()`),
/// so `AdService.showRewardedAd()` always resolves to "not earned" here —
/// these tests cover the UI/gating around that, not the ad itself (that's
/// what the on-device APK test is for).
void main() {
  Future<void> settle(WidgetTester tester, [int ticks = 10]) async {
    for (var i = 0; i < ticks; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('Completing the mission offers doubling the reward; declining still finishes normally', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: DailyMissionPage()));
    await settle(tester);

    await tester.enterText(find.byKey(const Key('daily_mission_answer_field')), 'Mi respuesta de hoy.');
    await settle(tester);
    await tester.tap(find.byKey(const Key('daily_mission_complete_button')));
    await settle(tester, 20); // celebration animation + delay

    expect(find.textContaining('+5 gracias'), findsOneWidget);
    expect(find.byKey(const Key('daily_mission_double_button')), findsOneWidget);

    // No real ad SDK in tests — tapping "duplicar" can't actually earn
    // anything, so the offer stays up rather than silently doubling.
    await tester.tap(find.byKey(const Key('daily_mission_double_button')));
    await settle(tester);
    expect(find.byKey(const Key('daily_mission_double_button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('daily_mission_finish_button')));
    await settle(tester);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('vdd:gracias_balance'), 35); // 30 seed + 5 mission reward, never doubled
  });

  testWidgets('Bonus mission offer appears once the main mission is already done today', (tester) async {
    final today = DateTime.now();
    final iso = '${today.year.toString().padLeft(4, '0')}-'
        '${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')}';
    SharedPreferences.setMockInitialValues({'vdd:daily_mission_date': iso});
    await tester.pumpWidget(const MaterialApp(home: DailyMissionPage()));
    await settle(tester);

    expect(find.text('Ya viviste tu Momento con Dios de hoy. Vuelve mañana por una nueva pregunta.'), findsOneWidget);
    expect(find.byKey(const Key('daily_mission_bonus_unlock_button')), findsOneWidget);

    // Watching the ad fails gracefully (no real ad SDK) — bonus stays
    // locked rather than unlocking for free.
    await tester.tap(find.byKey(const Key('daily_mission_bonus_unlock_button')));
    await settle(tester);
    expect(find.byKey(const Key('daily_mission_bonus_unlock_button')), findsOneWidget);
    expect(find.byKey(const Key('daily_mission_bonus_answer_field')), findsNothing);
  });

  testWidgets('Bonus mission offer is hidden entirely for a subscriber', (tester) async {
    final today = DateTime.now();
    final iso = '${today.year.toString().padLeft(4, '0')}-'
        '${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')}';
    SharedPreferences.setMockInitialValues({'vdd:daily_mission_date': iso, 'vdd:is_subscriber': true});
    await tester.pumpWidget(const MaterialApp(home: DailyMissionPage()));
    await settle(tester);

    expect(find.byKey(const Key('daily_mission_bonus_unlock_button')), findsNothing);
  });
}
