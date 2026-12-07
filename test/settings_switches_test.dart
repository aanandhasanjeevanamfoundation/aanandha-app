import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:as_foundation_app/screens/settings_screen.dart';
import 'package:as_foundation_app/services/settings_service.dart';
import 'package:as_foundation_app/theme/app_theme.dart';

void main() {
  testWidgets('settings switches turn on and off and are dark green', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(theme: buildAppTheme(), home: const SettingsScreen()),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);

    Switch sw(String title) => tester.widget<Switch>(
      find.descendant(
        of: find.widgetWithText(SwitchListTile, title),
        matching: find.byType(Switch),
      ),
    );

    // Push notifications: on -> off -> on.
    final before = appSettings.pushNotifications;
    await tester.tap(find.text('Push Notifications'));
    await tester.pump();
    expect(appSettings.pushNotifications, !before);
    expect(sw('Push Notifications').value, !before);
    await tester.tap(find.text('Push Notifications'));
    await tester.pump();
    expect(appSettings.pushNotifications, before);

    // Email updates.
    final mail = appSettings.emailUpdates;
    await tester.tap(find.text('Email Updates'));
    await tester.pump();
    expect(appSettings.emailUpdates, !mail);

    // Live session reminders.
    final live = appSettings.sessionReminders;
    await tester.tap(find.text('Live Session Reminders'));
    await tester.pump();
    expect(appSettings.sessionReminders, !live);

    // The ON track is dark green.
    final theme = Theme.of(tester.element(find.byType(SettingsScreen)));
    final track = theme.switchTheme.trackColor!.resolve({WidgetState.selected});
    expect(track, AppColors.greenDark);
  });
}
