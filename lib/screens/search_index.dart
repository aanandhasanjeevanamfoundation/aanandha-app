import 'package:flutter/material.dart';

import '../data/mock_data.dart';
import 'article_detail_screen.dart';
import 'articles_screen.dart';
import 'contact_screen.dart';
import 'faq_screen.dart';
import 'free_sessions_screen.dart';
import 'live_sessions_screen.dart';
import 'meditation_sound_screen.dart';
import 'membership_screen.dart';
import 'my_programs_screen.dart';
import 'notifications_screen.dart';
import 'payment_history_screen.dart';
import 'premium_sessions_screen.dart';
import 'programs_screen.dart';
import 'saved_articles_screen.dart';
import 'settings_screen.dart';
import 'yoga_screen.dart';

/// One thing the home search can find, and where it takes the member.
class SearchEntry {
  const SearchEntry({
    required this.title,
    required this.type,
    required this.icon,
    required this.onOpen,
    this.subtitle = '',
    this.keywords = '',
  });

  final String title, type, subtitle, keywords;
  final IconData icon;
  final VoidCallback onOpen;

  /// 3 = title starts with [q], 2 = title contains it, 1 = found elsewhere,
  /// 0 = no match.
  int score(String q) {
    final t = title.toLowerCase();
    if (t.startsWith(q)) return 3;
    if (t.contains(q)) return 2;
    final rest =
        '${subtitle.toLowerCase()} ${type.toLowerCase()} '
        '${keywords.toLowerCase()}';
    return rest.contains(q) ? 1 : 0;
  }
}

/// Everything searchable: app pages, articles, programs, sessions and shorts.
/// [open] pushes a screen, [onTab] switches the bottom tab
/// (0 Home, 1 Calendar, 2 Programs, 3 Community, 4 Profile) and [openFor]
/// opens a screen that also earns its daily coins.
List<SearchEntry> buildSearchIndex({
  required void Function(Widget screen) open,
  required ValueChanged<int> onTab,
  required void Function(String task, Widget screen) openFor,
}) {
  SearchEntry page(
    String title,
    IconData icon,
    VoidCallback onOpen, [
    String keywords = '',
  ]) => SearchEntry(
    title: title,
    type: 'Page',
    icon: icon,
    onOpen: onOpen,
    keywords: keywords,
  );

  return [
    // App pages.
    page(
      'Recorded Videos',
      Icons.play_circle_outline,
      () => open(const FreeSessionsScreen()),
      'videos shorts free sessions watch',
    ),
    page(
      'Live Sessions',
      Icons.videocam_outlined,
      () => open(const LiveSessionsScreen()),
      'live class daily join',
    ),
    page(
      'Premium Sessions',
      Icons.workspace_premium_outlined,
      () => open(const PremiumSessionsScreen()),
      'premium paid',
    ),
    page(
      'Programs',
      Icons.menu_book_outlined,
      () => open(const ProgramsScreen()),
      'courses weeks level',
    ),
    page(
      'My Programs',
      Icons.bookmark_outline,
      () => open(const MyProgramsScreen()),
      'registered enrolled',
    ),
    page(
      'Meditation',
      Icons.self_improvement,
      () => open(const MeditationSoundScreen()),
      'sound music calm record voice',
    ),
    page(
      'Yoga',
      Icons.accessibility_new,
      () => open(const YogaScreen()),
      'asana exercise',
    ),
    page(
      'Articles',
      Icons.article_outlined,
      () => open(const ArticlesScreen()),
      'read blog',
    ),
    page(
      'Saved Articles',
      Icons.favorite_border,
      () => open(const SavedArticlesScreen()),
      'bookmarks favourite',
    ),
    page(
      'Community',
      Icons.groups_outlined,
      () => onTab(3),
      'posts share members',
    ),
    page(
      'Calendar',
      Icons.calendar_month_outlined,
      () => onTab(1),
      'events schedule dates',
    ),
    page('Profile', Icons.person_outline, () => onTab(4), 'account name photo'),
    page(
      'Notifications',
      Icons.notifications_none,
      () => open(const NotificationsScreen()),
      'alerts messages',
    ),
    page(
      'Membership',
      Icons.card_membership,
      () => open(const MembershipScreen()),
      'plan subscribe premium',
    ),
    page(
      'Payment History',
      Icons.receipt_long_outlined,
      () => open(const PaymentHistoryScreen()),
      'payments invoices bills',
    ),
    page(
      'Settings',
      Icons.settings_outlined,
      () => open(const SettingsScreen()),
      'text size logout password language error log',
    ),
    page(
      'FAQ',
      Icons.help_outline,
      () => open(const FaqScreen()),
      'help questions',
    ),
    page(
      'Contact Us',
      Icons.support_agent,
      () => open(const ContactScreen()),
      'support help phone email',
    ),

    // Content.
    for (final a in articles)
      SearchEntry(
        title: a.title,
        type: 'Article',
        subtitle: '${a.category}  •  ${a.readMin} min read  •  ${a.summary}',
        icon: a.icon,
        onOpen: () => open(ArticleDetailScreen(article: a)),
      ),
    for (final p in programs)
      SearchEntry(
        title: p.title,
        type: 'Program',
        subtitle: '${p.weeks} weeks  •  ${p.level}  •  ${p.about}',
        icon: p.icon,
        onOpen: () => open(const ProgramsScreen()),
      ),
    for (final s in liveSessions)
      SearchEntry(
        title: s.title,
        type: 'Live Session',
        subtitle: '${s.date}  •  ${s.time}',
        icon: s.icon,
        onOpen: () => open(const LiveSessionsScreen()),
      ),
    for (final s in shorts)
      SearchEntry(
        title: s.title,
        type: 'Short',
        subtitle: s.duration,
        icon: Icons.play_circle_outline,
        onOpen: () => open(const FreeSessionsScreen()),
      ),
  ];
}
