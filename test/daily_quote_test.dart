import 'package:as_foundation_app/data/daily_quotes.dart';
import 'package:as_foundation_app/data/translations_ui.dart';
import 'package:as_foundation_app/screens/daily_quote_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('365 different quotes, one for each day', () {
    expect(dailyQuotes.length, 365);
    expect(dailyQuotes.toSet().length, 365);
    expect(quoteFor(DateTime(2027)), dailyQuotes.first);
    expect(quoteFor(DateTime(2027, 12, 31, 23, 59)), dailyQuotes.last);
    // Leap year: 31 December is day 366.
    expect(quoteFor(DateTime(2028, 12, 31)), dailyQuotes.first);
  });

  test('Every quote and button is translated in every language', () {
    final missing = [
      for (final code in ['ta', 'ml', 'kn'])
        for (final text in [...dailyQuotes, 'Share', 'Continue'])
          if (uiWord(code, text) == null) '$code: $text',
    ];
    expect(missing, isEmpty);
  });

  testWidgets('The quote screen opens only once a day', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDailyQuoteIfNew(context),
            child: const Text('open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text(quoteFor(DateTime.now())), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/images/universe.jpg',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(DailyQuoteScreen), findsNothing);
  });

  testWidgets('Continue opens the next page immediately', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: DailyQuoteScreen(
          date: DateTime(2027),
          nextPage: (_) => const Text('next page'),
        ),
      ),
    );

    await tester.tap(find.text('Continue'));
    await tester.pump();

    expect(find.text('next page'), findsOneWidget);
    expect(find.byType(DailyQuoteScreen), findsNothing);
  });
}
