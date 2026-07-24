import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:clama_a_el/app.dart';

void main() {
  testWidgets('Tapping the verse card reveals the verse of the day', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'vdd:onboarded': true});
    await initializeDateFormatting('es');
    await tester.pumpWidget(const ClamaAElApp());
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('Toca para recibir'), findsOneWidget);
    expect(find.text('VERSÍCULO DEL DÍA'), findsNothing);

    await tester.tap(find.text('Toca para recibir'));
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('Toca para recibir'), findsNothing);
    expect(find.text('VERSÍCULO DEL DÍA'), findsOneWidget);
    expect(find.text('Interpretar'), findsOneWidget);
    expect(find.text('Compartir'), findsOneWidget);
  });
}
