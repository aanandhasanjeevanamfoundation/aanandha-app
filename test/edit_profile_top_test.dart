import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:as_foundation_app/screens/edit_profile_screen.dart';
import 'package:as_foundation_app/theme/app_theme.dart';

void main() {
  testWidgets('edit profile top is not green', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(theme: buildAppTheme(), home: const EditProfileScreen()),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    final bar = tester.widget<AppBar>(find.byType(AppBar));
    expect(bar.backgroundColor, AppColors.cream);
    expect(find.text('Edit Profile'), findsOneWidget);
  });
}
