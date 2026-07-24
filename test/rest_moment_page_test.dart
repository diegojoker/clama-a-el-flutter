import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:clama_a_el/shared/widgets/rest_moment_page.dart';

void main() {
  testWidgets('Shows one of the bank phrases and auto-dismisses after ~2.5s, then calls onDone', (tester) async {
    var doneCalled = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Navigator(
          onGenerateRoute: (settings) => MaterialPageRoute(
            builder: (_) => RestMomentPage(onDone: () => doneCalled = true),
          ),
        ),
      ),
    );
    await tester.pump();

    final shownPhrase = kRestMomentPhrases.firstWhere((p) => find.text(p).evaluate().isNotEmpty, orElse: () => '');
    expect(shownPhrase, isNotEmpty, reason: 'one of the bank phrases should be showing');
    expect(doneCalled, isFalse);

    // Not dismissed yet just before the 2.5s mark.
    await tester.pump(const Duration(milliseconds: 2400));
    expect(find.text(shownPhrase), findsOneWidget);
    expect(doneCalled, isFalse);

    // Dismisses itself and fires onDone once the delay elapses.
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(find.text(shownPhrase), findsNothing);
    expect(doneCalled, isTrue);
  });
}
