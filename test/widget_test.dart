import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:clama_a_el/app.dart';

void main() {
  testWidgets('Home renders the verse-of-day card and mood chip', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'vdd:onboarded': true});
    await initializeDateFormatting('es');
    await tester.pumpWidget(const ClamaAElApp());
    // Home has looping animations (idle orb pulse, placeholder crossfade),
    // so settle with bounded pumps instead of pumpAndSettle.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('¿Qué hay en tu corazón hoy?'), findsOneWidget);
    expect(find.text('¿Cómo te sientes?'), findsOneWidget);

    final page = find.byType(ListView).first;
    for (var i = 0; i < 5; i++) {
      await tester.drag(page, const Offset(0, -600));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Hay algo esperándote hoy 🎁'), findsOneWidget);
  });
}
