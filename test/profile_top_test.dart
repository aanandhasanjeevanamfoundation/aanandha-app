import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:as_foundation_app/screens/profile_screen.dart';
import 'package:as_foundation_app/services/profile_service.dart';

void main() {
  for (final w in const [320.0, 360.0, 412.0]) {
    testWidgets('profile top fits ${w.toInt()}px wide', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = Size(w * 2, 1600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await appProfile.update(
        firstName: 'Abhinesh',
        lastName: 'Kumar Subramaniam',
      );
      await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(find.text('My Profile'), findsOneWidget);
      expect(find.text('Not a member yet'), findsOneWidget);
    });
  }
}
