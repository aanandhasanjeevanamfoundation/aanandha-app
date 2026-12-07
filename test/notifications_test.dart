import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:as_foundation_app/screens/notifications_screen.dart';
import 'package:as_foundation_app/services/notification_service.dart';
import 'package:as_foundation_app/services/settings_service.dart';
import 'package:as_foundation_app/widgets/notification_bell.dart';

void main() {
  setUp(() {
    appNotifications.clearAll();
    appSettings.setPush(true);
    appSettings.setSessionReminders(true);
  });

  testWidgets('Bell shows the unread number and updates when one arrives', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: NotificationBell())),
    );
    expect(find.text('1'), findsNothing);

    appNotifications.receive(title: 'A', body: 'first');
    await tester.pump();
    expect(find.text('1'), findsOneWidget);

    appNotifications.receive(title: 'B', body: 'second');
    await tester.pump();
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('Tapping a notification marks it read', (tester) async {
    appNotifications.receive(title: 'Hello', body: 'World');
    appNotifications.receive(title: 'Hi', body: 'There');
    await tester.pumpWidget(const MaterialApp(home: NotificationsScreen()));

    expect(appNotifications.unreadCount, 2);
    await tester.tap(find.text('Hello'));
    await tester.pump();
    expect(appNotifications.unreadCount, 1);

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark all as read'));
    await tester.pumpAndSettle();
    expect(appNotifications.unreadCount, 0);
  });

  test('Notifications are dropped when switched off in Settings', () {
    appSettings.setPush(false);
    appNotifications.receive(title: 'Muted', body: 'x');
    expect(appNotifications.items, isEmpty);

    appSettings.setPush(true);
    appSettings.setSessionReminders(false);
    appNotifications.receive(
      title: 'Session',
      body: 'x',
      kind: NotificationKind.session,
    );
    expect(appNotifications.items, isEmpty);
    appNotifications.receive(title: 'General', body: 'x');
    expect(appNotifications.items.length, 1);
  });
}
