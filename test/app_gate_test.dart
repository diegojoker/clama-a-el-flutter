import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:clama_a_el/app.dart';
import 'package:clama_a_el/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:clama_a_el/features/shell/presentation/pages/root_shell.dart';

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
  testWidgets('AppGate shows Onboarding on first launch (no vdd:onboarded)', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting('es');
    await tester.pumpWidget(const ClamaAElApp());
    await _settle(tester);

    expect(find.byType(OnboardingPage), findsOneWidget);
    expect(find.byType(RootShell), findsNothing);
    expect(find.text('Clama a Él'), findsOneWidget);

    await _teardown(tester);
  });

  testWidgets('AppGate goes straight to RootShell once vdd:onboarded is true', (tester) async {
    SharedPreferences.setMockInitialValues({'vdd:onboarded': true});
    await initializeDateFormatting('es');
    await tester.pumpWidget(const ClamaAElApp());
    await _settle(tester);

    expect(find.byType(RootShell), findsOneWidget);
    expect(find.byType(OnboardingPage), findsNothing);

    await _teardown(tester);
  });
}
