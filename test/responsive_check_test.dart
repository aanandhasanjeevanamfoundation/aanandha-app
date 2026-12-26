import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:as_foundation_app/screens/articles_screen.dart';
import 'package:as_foundation_app/screens/calendar_screen.dart';
import 'package:as_foundation_app/screens/community_screen.dart';
import 'package:as_foundation_app/screens/faq_screen.dart';
import 'package:as_foundation_app/screens/health_screen.dart';
import 'package:as_foundation_app/screens/home_screen.dart';
import 'package:as_foundation_app/screens/membership_screen.dart';
import 'package:as_foundation_app/screens/milestones_screen.dart';
import 'package:as_foundation_app/screens/my_programs_screen.dart';
import 'package:as_foundation_app/screens/profile_screen.dart';
import 'package:as_foundation_app/screens/programs_screen.dart';
import 'package:as_foundation_app/screens/progress_screen.dart';
import 'package:as_foundation_app/screens/settings_screen.dart';
import 'package:as_foundation_app/theme/app_theme.dart';
import 'package:as_foundation_app/widgets/design.dart';

/// Draws the main screens on small, normal and tall phones with normal and
/// large text, and fails when any of them reports a layout overflow.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The real app fonts, so text is measured like on a phone (not the wide
  // square test font).
  setUpAll(() async {
    Future<void> load(String family, List<String> files) async {
      final l = FontLoader(family);
      for (final f in files) {
        l.addFont(rootBundle.load('assets/fonts/$f'));
      }
      await l.load();
    }
    await load('Poppins', [
      'Poppins-Regular.ttf',
      'Poppins-Medium.ttf',
      'Poppins-SemiBold.ttf',
      'Poppins-Bold.ttf',
    ]);
    await load('DMSerifDisplay', ['DMSerifDisplay-Regular.ttf']);
  });

  final screens = <String, Widget Function()>{
    'Home': () => HomeScreen(onTab: (_) {}, onMenu: () {}),
    'Calendar': () => const CalendarScreen(),
    'Health': () => const HealthScreen(),
    'Community': () => const CommunityScreen(),
    'Profile': () => const ProfileScreen(),
    'Milestones': () => const MilestonesScreen(),
    'Progress': () => const ProgressScreen(),
    'Programs': () => const ProgramsScreen(),
    'Articles': () => const ArticlesScreen(),
    'MyPrograms': () => const MyProgramsScreen(),
    'Membership': () => const MembershipScreen(),
    'Settings': () => const SettingsScreen(),
    'Faq': () => const FaqScreen(),
  };
  const sizes = <String, Size>{
    'small 320x568': Size(320, 568),
    'phone 360x640': Size(360, 640),
    'phone 393x852': Size(393, 852),
    'big 430x932': Size(430, 932),
  };
  const scales = [1.0, 1.2];

  for (final s in screens.entries) {
    for (final z in sizes.entries) {
      for (final t in scales) {
        testWidgets('${s.key} @ ${z.key} text x$t', (tester) async {
          SharedPreferences.setMockInitialValues({});
          tester.view.physicalSize = z.value * 2;
          tester.view.devicePixelRatio = 2;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final problems = <String>[];
          final old = FlutterError.onError;
          FlutterError.onError = (d) {
            final m = d.exceptionAsString();
            if (m.contains('overflowed')) {
              final w = RegExp(r'(?:Row|Column|Flex)[^\n]*lib/[^\s]+').firstMatch(d.toString())?.group(0) ?? '';
              problems.add('${m.split('\n').first}  $w');
            }
          };
          
          await tester.pumpWidget(
            MaterialApp(
              theme: buildAppTheme(),
              builder: (c, child) => MediaQuery(
                data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(t)),
                child: child!,
              ),
              home: Scaffold(
                extendBody: true,
                body: s.value(),
                bottomNavigationBar: FloatingNavBar(
                  index: 0,
                  onChanged: (_) {},
                  items: const [
                    NavItem(Icons.home, Icons.home, 'Home'),
                    NavItem(Icons.event, Icons.event, 'Calendar'),
                    NavItem(Icons.favorite, Icons.favorite, 'Health'),
                    NavItem(Icons.people, Icons.people, 'Community'),
                    NavItem(Icons.person, Icons.person, 'Profile'),
                  ],
                ),
              ),
            ),
          );
          await tester.pump(const Duration(seconds: 2));
          tester.takeException();
          FlutterError.onError = old;
          expect(problems, isEmpty, reason: problems.toSet().join('\n'));
        });
      }
    }
  }
}

