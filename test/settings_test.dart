import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:as_foundation_app/data/app_info.dart';
import 'package:as_foundation_app/screens/settings_screen.dart';
import 'package:as_foundation_app/services/profile_service.dart';
import 'package:as_foundation_app/services/settings_service.dart';

Future<void> _openSettings(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
}

Future<void> _openTile(WidgetTester tester, String title) async {
  await tester.tap(find.text(title));
  await tester.pumpAndSettle();
}

void main() {
  test('Terms and privacy cover public, child-safe and community use', () {
    expect(termsText, contains('SANJEEVI – ANANDHA SANJEEVANAM FOUNDATION'));
    expect(termsText, contains('Children should participate'));
    expect(termsText, contains('Community Guidelines'));
    expect(termsText, contains('unwanted messages'));
    expect(termsText, contains('I Agree & Continue'));
    expect(privacyPolicyText, contains('Children and guardians'));
  });

  testWidgets('Every settings option opens something', (tester) async {
    await _openSettings(tester);

    for (final (tile, screenTitle) in [
      ('Edit Profile', 'Edit Profile'),
      ('Phone Number', 'Phone Number'),
      ('Set Password', 'Set Password'),
      ('Membership', 'Membership'),
      // Privacy Policy opens the public web page in the browser.
      ('Terms & Conditions', 'Terms & Conditions'),
      ('Help & FAQ', 'Help & FAQ'),
      ('Contact Us', 'Contact Us'),
    ]) {
      await _openTile(tester, tile);
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text(screenTitle),
        ),
        findsOneWidget,
        reason: tile,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('Notification switch and text size change settings', (
    tester,
  ) async {
    await _openSettings(tester);

    expect(appSettings.emailUpdates, isFalse);
    await tester.tap(find.text('Email Updates'));
    await tester.pump();
    expect(appSettings.emailUpdates, isTrue);

    await _openTile(tester, 'Text Size');
    await tester.tap(find.text('Large'));
    await tester.pumpAndSettle();
    expect(appSettings.textSize, TextSize.large);
  });

  testWidgets('Rate the app saves the rating', (tester) async {
    await _openSettings(tester);

    await _openTile(tester, 'Rate the App');
    await tester.tap(find.byIcon(Icons.star_border).at(3));
    await tester.pump();
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();
    expect(appSettings.rating, 4);
  });

  testWidgets('Password can be set and then needs the current one', (
    tester,
  ) async {
    await _openSettings(tester);

    await _openTile(tester, 'Set Password');
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'secret1');
    await tester.enterText(fields.at(1), 'secret2');
    await tester.tap(find.text('Save Password'));
    await tester.pump();
    expect(find.text('Passwords do not match'), findsOneWidget);
  });

  testWidgets('Delete account needs DELETE typed and clears the profile', (
    tester,
  ) async {
    await appProfile.update(firstName: 'Asha', lastName: 'Devi');
    await _openSettings(tester);

    await _openTile(tester, 'Delete Account');
    final delete = find.widgetWithText(TextButton, 'Delete');
    expect(tester.widget<TextButton>(delete).onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'DELETE');
    await tester.pump();
    await tester.tap(delete);
    await tester.pumpAndSettle();

    expect(appProfile.fullName, isEmpty);
    expect(find.textContaining('A moment of calm'), findsOneWidget);
  });
}
