import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:as_foundation_app/screens/body_details_screen.dart';
import 'package:as_foundation_app/screens/body_report_screen.dart';
import 'package:as_foundation_app/widgets/milestones_button.dart';

void main() {
  testWidgets('Milestones: details form, then the report, the club, the race', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1080, 5000);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: MilestonesButton())),
    );

    await tester.tap(find.text('Milestones'));
    await tester.pumpAndSettle();
    expect(find.byType(BodyDetailsScreen), findsOneWidget);

    // Nothing filled: it stays on the form.
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.byType(BodyDetailsScreen), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '30');
    await tester.enterText(fields.at(1), '170');
    await tester.enterText(fields.at(2), '65');
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Female').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.byType(BodyReportScreen), findsOneWidget);
    expect(find.text('22.5'), findsOneWidget); // 65 kg at 170 cm
    expect(find.text('Normal'), findsOneWidget);
    expect(find.text('53.5 - 72.0 kg'), findsOneWidget);
    expect(await BodyDetailsScreen.filled(), isTrue);

    await tester.tap(find.text('Milestones').last);
    await tester.pumpAndSettle();
    expect(find.text('Race Club'), findsOneWidget);
    // Not logged in: no members, but the race can still be run.
    expect(find.text('Login to join the Race Club'), findsOneWidget);

    await tester.tap(find.text('Start Race'));
    // The journey page animates for ever, so no pumpAndSettle here.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('3'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('GO!'), findsNothing);
  });

  test('BMI categories and the weekly average', () {
    expect(bmiCategory(18), 'Underweight');
    expect(bmiCategory(24.9), 'Normal');
    expect(bmiCategory(27), 'Overweight');
    expect(bmiCategory(31), 'Obese');
    final rows = reportRows([
      BodyEntry(DateTime(2026, 12, 7), 60),
      BodyEntry(DateTime(2026, 12, 9), 62),
    ], 'Weekly');
    expect(rows, [('07/12/2026', 61.0)]);
  });
}
