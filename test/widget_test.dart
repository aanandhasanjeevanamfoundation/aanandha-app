import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:as_foundation_app/main.dart';
import 'package:as_foundation_app/screens/edit_profile_screen.dart';
import 'package:as_foundation_app/screens/register_screen.dart';
import 'package:as_foundation_app/services/profile_service.dart';

void main() {
  _editProfileTests();

  testWidgets('Registration requires Terms & Conditions acceptance', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));

    expect(find.text('I Agree & Continue'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );

    await tester.tap(find.byType(Checkbox));
    await tester.pump();

    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
    );
  });

  testWidgets('Opens on Register; Login asks for email and password', (tester) async {
    // showIntro: false = the intro video was already seen on this phone.
    await tester.pumpWidget(const MyApp(showIntro: false));
    await tester.pumpAndSettle();
    expect(find.text('Personal Details'), findsOneWidget);
    expect(find.text('Set Password *'), findsOneWidget);

    // "Already have an account? Login" is one rich text line.
    final loginLink = find.textContaining('Already have an account', findRichText: true);
    await tester.ensureVisible(loginLink);
    await tester.tap(loginLink);
    await tester.pumpAndSettle();
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Register'), findsOneWidget);
  });
}

void _editProfileTests() {
  testWidgets('Edit profile saves name and email', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: EditProfileScreen()));

    await tester.enterText(
      find.widgetWithText(TextFormField, 'First Name *'),
      'Asha',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Last Name *'),
      'Devi',
    );
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'bad');
    await tester.ensureVisible(find.text('Save Changes'));
    await tester.tap(find.text('Save Changes'));
    await tester.pump();
    expect(find.text('Enter a valid email'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'asha@example.com',
    );
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(appProfile.fullName, 'Asha Devi');
    expect(appProfile.email, 'asha@example.com');
  });
}
