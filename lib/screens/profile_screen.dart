import 'package:share_plus/share_plus.dart';
import 'package:flutter/material.dart' hide Text;

import '../widgets/app_text.dart';


import '../data/app_info.dart';
import '../services/notification_service.dart';
import '../services/profile_service.dart';
import '../services/saved_articles.dart';
import '../theme/app_theme.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/ui.dart';
import 'edit_profile_screen.dart';
import 'faq_screen.dart';
import 'login_screen.dart';
import '../services/auth_service.dart';
import '../services/rewards_service.dart';
import 'membership_screen.dart';
import 'my_programs_screen.dart';
import 'notifications_screen.dart';
import 'payment_history_screen.dart';
import 'saved_articles_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  /// Opens the phone's share sheet (WhatsApp and others) with the link of the
  /// app's download page.
  Future<void> _invite(BuildContext context) async {
    await SharePlus.instance.share(
      ShareParams(
        text:
            'Join me on the Aanandha Sanjeevanam app for meditation, '
            'yoga and wellness programs.\n\n'
            'Download the app: https://aara-api.aanandhasanjeevanam.com/',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListenableBuilder(
        listenable: Listenable.merge([
          appProfile,
          savedArticles,
          appNotifications,
        ]),
        builder: (context, _) {
          final unread = appNotifications.unreadCount;
          final saved = savedArticles.titles.length;
          return ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              MediaQuery.paddingOf(context).top + 12,
              16,
              130,
            ),
            children: [
              // Top of the page: the title with an edit button, then one flat
              // card with the photo, name, contact and member ID.
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'My Profile',
                      style: TextStyle(
                        fontFamily: AppFonts.heading,
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: AppColors.greenDark,
                      ),
                    ),
                  ),
                  Material(
                    color: AppColors.mint,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => _open(context, const EditProfileScreen()),
                      child: const SizedBox(
                        width: 46,
                        height: 46,
                        child: Icon(
                          Icons.edit_outlined,
                          size: 21,
                          color: AppColors.greenDark,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              InkWell(
                borderRadius: BorderRadius.circular(28),
                onTap: () => _open(context, const EditProfileScreen()),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.mint,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Row(
                    children: [
                      const ProfileAvatar(radius: 38),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              appProfile.displayName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: AppFonts.heading,
                                fontSize: 20,
                                height: 1.2,
                                fontWeight: FontWeight.w700,
                                color: AppColors.greenDark,
                              ),
                            ),
                            if (appProfile.phone.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  '+91 ${appProfile.phone}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ),
                            if (appProfile.email.isNotEmpty)
                              Text(
                                appProfile.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: AppColors.muted,
                                ),
                              ),
                            const SizedBox(height: 10),
                            ListenableBuilder(
                              listenable: appRewards,
                              builder: (context, _) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  appRewards.isMember
                                      ? 'Active Member'
                                      : 'Not a member yet',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.greenDark,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ListenableBuilder(
                listenable: appRewards,
                builder: (context, _) => SoftCard(
                  shadow: false,
                  onTap: () => _open(context, const MembershipScreen()),
                  child: Row(
                    children: [
                      const IconBadge(icon: Icons.verified_user),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Membership Status',
                              style: TextStyle(
                                fontSize: 15,
                                color: AppColors.muted,
                              ),
                            ),
                            Text(
                              appRewards.isMember ? 'Active' : 'Not a member',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: appRewards.isMember
                                    ? AppColors.green
                                    : AppColors.muted,
                              ),
                            ),
                            Text(
                              appRewards.isMember
                                  ? '${appRewards.registered.length} '
                                        '${appRewards.registered.length == 1 ? 'program' : 'programs'} joined'
                                  : 'Join a program to become a member',
                              style: const TextStyle(fontSize: 15),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: AppColors.muted),
                    ],
                  ),
                ),
              ),
              _Group(
                title: 'Account',
                children: [
                  _Option(
                    icon: Icons.person_outline,
                    label: 'Personal Details',
                    onTap: () => _open(context, const EditProfileScreen()),
                  ),
                  _Option(
                    icon: Icons.card_membership,
                    label: 'Membership',
                    onTap: () => _open(context, const MembershipScreen()),
                  ),
                  _Option(
                    icon: Icons.history,
                    label: 'Payment History',
                    onTap: () => _open(context, const PaymentHistoryScreen()),
                  ),
                ],
              ),
              _Group(
                title: 'My Activity',
                children: [
                  _Option(
                    icon: Icons.event_note,
                    label: 'My Programs',
                    onTap: () => _open(context, const MyProgramsScreen()),
                  ),
                  _Option(
                    icon: Icons.bookmark_border,
                    label: 'Saved Articles',
                    detail: saved == 0 ? null : '$saved',
                    onTap: () => _open(context, const SavedArticlesScreen()),
                  ),
                  _Option(
                    icon: Icons.notifications_none,
                    label: 'Notifications',
                    detail: unread == 0 ? null : '$unread new',
                    onTap: () => _open(context, const NotificationsScreen()),
                  ),
                ],
              ),
              _Group(
                title: 'More',
                children: [
                  _Option(
                    icon: Icons.group_add_outlined,
                    label: 'Invite Friends',
                    onTap: () => _invite(context),
                  ),
                  _Option(
                    icon: Icons.help_outline,
                    label: 'Help & FAQ',
                    onTap: () => _open(context, const FaqScreen()),
                  ),
                  _Option(
                    icon: Icons.settings_outlined,
                    label: 'Settings',
                    onTap: () => _open(context, const SettingsScreen()),
                  ),
                  _Option(
                    icon: Icons.info_outline,
                    label: 'About',
                    detail: 'v$appVersion',
                    onTap: () => showAboutDialog(
                      context: context,
                      applicationName: 'Aanandha Sanjeevanam',
                      applicationVersion: appVersion,
                      applicationLegalese: 'Aanandha Sanjeevanam Foundation',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () async {
                  final navigator = Navigator.of(context);
                  await appAuth.signOut();
                  navigator.pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (_) => false,
                  );
                },
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  foregroundColor: Colors.redAccent,
                  side: const BorderSide(color: Colors.redAccent),
                ),
                icon: const Icon(Icons.logout),
                label: const Text('Logout'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text(
              title,
              style: const TextStyle(
                fontFamily: AppFonts.heading,
                fontSize: 15,
                color: AppColors.green,
              ),
            ),
          ),
          SoftCard(
            shadow: false,
            padding: EdgeInsets.zero,
            child: Column(children: children),
          ),
        ],
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.icon,
    required this.label,
    required this.onTap,
    this.detail,
  });

  final IconData icon;
  final String label;
  final String? detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.green),
      title: Text(label),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (detail != null)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Text(
                detail!,
                style: const TextStyle(
                  color: AppColors.green,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          const Icon(Icons.chevron_right, color: AppColors.muted),
        ],
      ),
      onTap: onTap,
    );
  }
}
