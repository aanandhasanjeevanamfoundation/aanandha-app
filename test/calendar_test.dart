import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:as_foundation_app/data/mock_data.dart';
import 'package:as_foundation_app/screens/calendar_screen.dart';

Finder get _monthTitle => find.textContaining(
  RegExp(
    r'^(January|February|March|April|May|June|July|August|September|October|November|December)$',
  ),
);

void main() {
  setUp(() => TestWidgetsFlutterBinding.ensureInitialized());
  alignmentTests();

  testWidgets('Month grid shows days and navigates between months', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const MaterialApp(home: CalendarScreen()));

    final start = tester.widget<Text>(_monthTitle.last).data;
    for (final day in ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']) {
      expect(find.text(day), findsOneWidget);
    }
    expect(find.text('1'), findsWidgets);

    await tester.tap(find.byTooltip('Next month'));
    await tester.pump();
    final next = tester.widget<Text>(_monthTitle.last).data;
    expect(next, isNot(start));

    await tester.tap(find.byTooltip('Previous month'));
    await tester.pump();
    expect(tester.widget<Text>(_monthTitle.last).data, start);
  });

  testWidgets('Tapping an event day lists that day\'s events', (tester) async {
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const MaterialApp(home: CalendarScreen()));

    // Walk to October 2026, which has sample events on the 16th.
    final target = DateTime(2026, 10, 16);
    final now = DateTime.now();
    final months = (target.year - now.year) * 12 + target.month - now.month;
    for (var i = 0; i < months.abs(); i++) {
      await tester.tap(
        find.byTooltip(months > 0 ? 'Next month' : 'Previous month'),
      );
      await tester.pump();
    }
    await tester.tap(find.text('16').last);
    await tester.pump();

    final onThatDay = events.where((e) => e.date == target).toList();
    expect(onThatDay, isNotEmpty);
    expect(find.text('16 October 2026'), findsOneWidget);
    expect(find.text(onThatDay.first.title), findsWidgets);
  });
}

void alignmentTests() {
  testWidgets('Every date sits under its weekday and every circle is round', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const MaterialApp(home: CalendarScreen()));

    const names = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    final headerX = [for (final n in names) tester.getCenter(find.text(n)).dx];

    final now = DateTime.now();
    final first = DateTime(now.year, now.month);
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final rowTops = <double>[];
    for (var day = 1; day <= daysInMonth; day++) {
      final col = (first.weekday % 7 + day - 1) % 7;
      final center = tester.getCenter(find.text('$day').last);
      expect(
        center.dx,
        closeTo(headerX[col], 1.0),
        reason: 'day $day should sit under ${names[col]}',
      );
      if (col == 0) rowTops.add(center.dy);
    }
    // Rows are evenly spaced.
    for (var i = 2; i < rowTops.length; i++) {
      expect(
        rowTops[i] - rowTops[i - 1],
        closeTo(rowTops[1] - rowTops[0], 1.0),
      );
    }

    // Every circle is as wide as it is tall.
    for (final box in tester.widgetList<DecoratedBox>(
      find.byType(DecoratedBox),
    )) {
      final decoration = box.decoration;
      if (decoration is BoxDecoration && decoration.shape == BoxShape.circle) {
        final size = tester.getSize(find.byWidget(box));
        expect(size.width, closeTo(size.height, 0.01));
      }
    }
  });
}
