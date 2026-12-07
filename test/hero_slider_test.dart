import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:as_foundation_app/widgets/hero_slider.dart';

void main() {
  testWidgets('Slider moves to the next page on its own and loops', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: HeroSlider(
            height: 100,
            interval: Duration(seconds: 2),
            children: [Text('one'), Text('two'), Text('three')],
          ),
        ),
      ),
    );

    PageView view() => tester.widget<PageView>(find.byType(PageView));
    int page() => view().controller!.page!.round();
    expect(page(), 0);

    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    expect(page(), 1);

    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    expect(page(), 2);

    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    expect(page(), 0);
  });

  testWidgets('Swiping changes the page', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: HeroSlider(height: 100, children: [Text('one'), Text('two')]),
        ),
      ),
    );

    await tester.drag(find.byType(PageView), const Offset(-400, 0));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('two'), findsOneWidget);
  });
}
