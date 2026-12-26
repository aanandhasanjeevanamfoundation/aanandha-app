import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'calendar_screen.dart';
import 'google_calendar_screen.dart';
import 'community_screen.dart';
import 'daily_quote_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'health_screen.dart';
import '../services/remote_data.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';
import '../widgets/design.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _index = 0;

  /// Tabs opened so far. Only these are built, so the app opens fast: the
  /// other tabs are built the first time they are tapped, then kept alive.
  final _opened = <int>{0};
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    appData.refresh();
    WidgetsBinding.instance.addObserver(this);
    // Today's quote after the first screen is drawn, then (once) the Google
    // Calendar question.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (mounted) await showDailyQuoteIfNew(context);
      if (mounted) await offerGoogleCalendar(context);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // A phone may keep the app open overnight, so check again on return.
    if (state == AppLifecycleState.resumed) showDailyQuoteIfNew(context);
  }

  void _go(int index) {
    // Tapping Home always shows the full Home page again.
    if (index == 0) homeReset.value++;
    setState(() {
      _index = index;
      _opened.add(index);
    });
  }

  Widget _tab(int i, Widget Function() build) =>
      _opened.contains(i) ? build() : const SizedBox.shrink();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.cream,
      child: Scaffold(
        key: _scaffoldKey,
        drawer: AppDrawer(onTab: _go),
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: IndexedStack(
          index: _index,
          children: [
            HomeScreen(
              onTab: _go,
              onMenu: () => _scaffoldKey.currentState?.openDrawer(),
            ),
            _tab(1, () => const CalendarScreen()),
            // The Health page's animations run only while its tab is open.
            _tab(
              2,
              () => TickerMode(
                enabled: _index == 2,
                child: const HealthScreen(),
              ),
            ),
            _tab(3, () => const CommunityScreen()),
            _tab(4, () => const ProfileScreen()),
          ],
        ),
        bottomNavigationBar: FloatingNavBar(
          index: _index,
          onChanged: _go,
          items: const [
            NavItem(LucideIcons.house, LucideIcons.house, 'Home'),
            NavItem(
              LucideIcons.calendarDays,
              LucideIcons.calendarDays,
              'Calendar',
            ),
            NavItem(LucideIcons.heartPulse, LucideIcons.heartPulse, 'Health'),
            NavItem(LucideIcons.users, LucideIcons.users, 'Community'),
            NavItem(LucideIcons.user, LucideIcons.user, 'Profile'),
          ],
        ),
      ),
    );
  }
}
