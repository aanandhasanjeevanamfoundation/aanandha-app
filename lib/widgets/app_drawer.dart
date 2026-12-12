import 'package:flutter/material.dart' hide Text;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'app_text.dart';
import 'language_sheet.dart';
import 'theme_sheet.dart';

import '../screens/articles_screen.dart';
import '../screens/live_sessions_screen.dart';
import '../screens/login_screen.dart';
import '../screens/premium_screen.dart';
import '../screens/programs_screen.dart';
import '../screens/settings_screen.dart';
import '../services/auth_service.dart';
import '../services/language_service.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';
import 'profile_avatar.dart';

/// Side menu opened from the Home screen's menu button. It is part of the
/// main shell, so it covers the whole screen including the bottom bar.
class AppDrawer extends StatefulWidget {
  const AppDrawer({super.key, required this.onTab});

  /// Switches the bottom navigation tab (0 Home, 1 Calendar, 2 Health, 3 Community, 4 Profile).
  final ValueChanged<int> onTab;

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> {
  static const _pictures = 12; // assets/images/mudra/mudra_1..12.webp

  /// The next drawing to show. The menu is built again each time it opens, so
  /// every opening shows the next mudra picture, in turn.
  static var _nextPicture = 0;
  late final _picture = (_nextPicture++ % _pictures) + 1;

  @override
  Widget build(BuildContext context) {
    void goTab(int index) {
      Navigator.of(context).pop();
      widget.onTab(index);
    }

    void open(Widget screen) {
      final navigator = Navigator.of(context);
      navigator.pop();
      navigator.push(MaterialPageRoute(builder: (_) => screen));
    }

    Widget item(IconData icon, String label, VoidCallback onTap) {
      return ListTile(
        dense: true,
        visualDensity: const VisualDensity(vertical: -2),
        minLeadingWidth: 28,
        contentPadding: const EdgeInsets.symmetric(horizontal: 22),
        leading: Icon(icon, color: AppColors.accent, size: 22),
        title: Text(label, style: const TextStyle(fontSize: 15)),
        onTap: onTap,
      );
    }

    const divider = Divider(height: 10, indent: 22, endIndent: 22);

    return Drawer(
      backgroundColor: AppColors.cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(32)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            // The full logo (tree emblem with the name).
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: EdgeInsets.all(AppColors.dark ? 8 : 0),
                  decoration: BoxDecoration(
                    color: AppColors.dark ? Colors.white : null,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Image.asset(
                    'assets/images/logo_full.webp',
                    width: 220,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
            divider,
            // The menu names and the drawing share one area. The drawing fills
            // the space under the last name, so it never covers a name; on a
            // short screen the area scrolls instead.
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          item(LucideIcons.house, 'Home', () => goTab(0)),
                          item(
                            LucideIcons.calendarDays,
                            'Calendar',
                            () => goTab(1),
                          ),
                          item(
                            LucideIcons.heartPulse,
                            'Health',
                            () => goTab(2),
                          ),
                          item(
                            LucideIcons.bookOpen,
                            'Programs',
                            () => open(const ProgramsScreen()),
                          ),
                          item(LucideIcons.users, 'Community', () => goTab(3)),
                          divider,
                          item(
                            LucideIcons.newspaper,
                            'Articles',
                            () => open(const ArticlesScreen()),
                          ),
                          item(
                            LucideIcons.video,
                            'Live Zoom Sessions',
                            () => open(const LiveSessionsScreen()),
                          ),
                          item(
                            LucideIcons.crown,
                            'Premium Content',
                            () => open(const PremiumScreen()),
                          ),
                          divider,
                          item(LucideIcons.user, 'My Profile', () => goTab(4)),
                          item(LucideIcons.languages, 'Language', () {
                            final navigator = Navigator.of(context);
                            navigator.pop();
                            pickLanguage(navigator.context);
                          }),
                          item(LucideIcons.palette, 'Theme', () {
                            final navigator = Navigator.of(context);
                            navigator.pop();
                            pickTheme(navigator.context);
                          }),
                          item(
                            LucideIcons.settings,
                            'Settings',
                            () => open(const SettingsScreen()),
                          ),
                          Expanded(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                minHeight: 150,
                                maxHeight: 150,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  12,
                                  6,
                                  12,
                                  8,
                                ),
                                child: IgnorePointer(
                                  child: Image.asset(
                                    'assets/images/mudra/mudra_$_picture.webp',
                                    fit: BoxFit.contain,
                                    alignment: Alignment.bottomCenter,
                                    cacheWidth: 900,
                                    errorBuilder: (_, _, _) =>
                                        const SizedBox.shrink(),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            divider,
            // Profile at the bottom of the menu, with a small logout icon.
            ListenableBuilder(
              listenable: appProfile,
              builder: (context, _) => Padding(
                padding: const EdgeInsets.fromLTRB(0, 0, 8, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: ListTile(
                        onTap: () => goTab(4),
                        contentPadding: const EdgeInsets.only(left: 22),
                        leading: ProfileAvatar(radius: 20),
                        title: Text(
                          appProfile.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          appProfile.phone.isEmpty
                              ? 'View profile'
                              : '+91 ${appProfile.phone}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: tr('Logout'),
                      icon: const Icon(
                        LucideIcons.logOut,
                        color: Colors.redAccent,
                        size: 20,
                      ),
                      onPressed: () async {
                        final navigator = Navigator.of(context);
                        await appAuth.signOut();
                        navigator.pushAndRemoveUntil(
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(),
                          ),
                          (_) => false,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }
}
