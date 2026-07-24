import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:clama_a_el/app.dart';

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
  testWidgets('Gracias: claiming a free action pays out once, purchases stay a placeholder', (tester) async {
    SharedPreferences.setMockInitialValues({'vdd:onboarded': true});
    await initializeDateFormatting('es');
    await tester.pumpWidget(const ClamaAElApp());
    await _settle(tester);

    await tester.tap(find.text('Gracias'));
    await _settle(tester);

    final balanceDisplay = find.byKey(const Key('gracias_balance_display'));
    expect(tester.widget<Text>(balanceDisplay).data, '30');

    final claimButton = find.widgetWithText(ElevatedButton, '+3');
    await tester.tap(claimButton);
    await _settle(tester, 45); // let the confirmation SnackBar's ~4s run its course

    // Balance goes from 30 to 33, and the action becomes non-repeatable.
    expect(tester.widget<Text>(balanceDisplay).data, '33');
    expect(find.text('Listo ✓'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, '+3').evaluate().isEmpty, isTrue);

    // Re-tapping the now-disabled action does nothing further.
    final doneButton = find.widgetWithText(ElevatedButton, 'Listo ✓');
    expect(tester.widget<ElevatedButton>(doneButton).onPressed, isNull);

    // Purchase cards don't silently mint currency — they show a dialog.
    await tester.dragUntilVisible(
      find.text(r'$0.99'),
      find.byType(ListView).first,
      const Offset(0, -400),
    );
    await _settle(tester);
    await tester.tap(find.text(r'$0.99'));
    await _settle(tester);

    // "Ajustes" tab (still mounted offstage via IndexedStack) has its own
    // "Próximamente" placeholder text, so scope to the dialog itself.
    final dialog = find.byType(AlertDialog);
    expect(find.descendant(of: dialog, matching: find.text('Próximamente')), findsOneWidget);
    expect(
      find.descendant(of: dialog, matching: find.text('Las compras dentro de la app estarán disponibles próximamente.')),
      findsOneWidget,
    );

    await tester.tap(find.descendant(of: dialog, matching: find.text('Entendido')));
    await _settle(tester);

    // Scrolled far down to reach the price cards, the header (and its
    // lazily-built balance Text) is off the lazy ListView's build window —
    // scroll back up before reading it again.
    await tester.dragUntilVisible(balanceDisplay, find.byType(ListView).first, const Offset(0, 400));
    await _settle(tester);
    expect(tester.widget<Text>(balanceDisplay).data, '33');

    await _teardown(tester);
  });
}
