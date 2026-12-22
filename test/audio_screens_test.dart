import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:as_foundation_app/screens/free_sessions_screen.dart';
import 'package:as_foundation_app/screens/meditation_sound_screen.dart';
import 'package:as_foundation_app/screens/premium_sessions_screen.dart';
import 'package:as_foundation_app/services/audio_service.dart';
import 'package:as_foundation_app/services/profile_service.dart';
import 'package:as_foundation_app/widgets/profile_avatar.dart';

Future<void> _tall(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.resetPhysicalSize);
}

void main() {
  testWidgets('Free and premium sessions list every sound', (tester) async {
    await _tall(tester);
    for (final screen in const [
      FreeSessionsScreen(),
      PremiumSessionsScreen(),
    ]) {
      await tester.pumpWidget(MaterialApp(home: screen));
      for (final track in soundTracks) {
        expect(find.text(track.title), findsOneWidget);
      }
      expect(find.byIcon(LucideIcons.play), findsNWidgets(soundTracks.length));
    }
  });

  testWidgets('A meditation length can be chosen', (tester) async {
    await _tall(tester);
    await tester.pumpWidget(const MaterialApp(home: MeditationSoundScreen()));
    expect(find.text('Start Meditation'), findsOneWidget);

    await tester.tap(find.text('Steady focus'));
    await tester.pump();
    expect(find.text('Start Meditation'), findsOneWidget);

    await tester.tap(find.text('Start Meditation'));
    await tester.pumpAndSettle();
    expect(find.text('15-minute guided session'), findsOneWidget);
  });

  test('formatDuration shows minutes and seconds', () {
    expect(formatDuration(const Duration(seconds: 75)), '01:15');
    expect(
      formatDuration(const Duration(hours: 1, minutes: 2, seconds: 3)),
      '1:02:03',
    );
  });

  testWidgets('Avatar shows the member initials without a photo', (
    tester,
  ) async {
    await appProfile.update(firstName: 'Asha', lastName: 'Devi');
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ProfileAvatar())));
    expect(find.text('AD'), findsOneWidget);
  });
}
