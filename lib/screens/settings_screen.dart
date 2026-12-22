import 'package:flutter/material.dart' hide Text;

import '../widgets/app_text.dart';
import '../widgets/language_sheet.dart';

import '../data/app_info.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/link_service.dart';
import '../services/language_service.dart';
import '../services/meditation_alarm_service.dart';
import '../services/notification_service.dart';
import '../services/profile_service.dart';
import '../services/push_service.dart';
import '../services/saved_articles.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../widgets/plain_app_bar.dart';
import '../widgets/ui.dart';
import 'change_password_screen.dart';
import 'change_phone_screen.dart';
import 'contact_screen.dart';
import 'edit_profile_screen.dart';
import 'faq_screen.dart';
import 'legal_screen.dart';
import 'login_screen.dart';
import 'membership_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  void _goToLogin(BuildContext context) => Navigator.of(context)
      .pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );

  /// Some phones (vivo, Xiaomi, OnePlus, Oppo) stop a closed app to save
  /// battery, and its notifications stop with it.
  void _batteryTip(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        icon: Icon(Icons.battery_charging_full, color: AppColors.accent),
        title: const Text('Keep notifications working'),
        content: const Text(
          'To get messages when the app is closed:\n\n'
          '1. Battery: set this app to "Unrestricted" or "No restrictions".\n'
          '2. Autostart: switch it ON (vivo, Xiaomi, Oppo).\n'
          '3. Lock the app in the recent apps list.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialog).pop();
              appPush.openBatterySettings();
            },
            child: const Text('Open battery settings'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickTextSize(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.cream,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _SheetTitle('Text Size'),
            for (final size in TextSize.values)
              ListTile(
                title: Text(tr(size.label)),
                trailing: size == appSettings.textSize
                    ? Icon(Icons.check, color: AppColors.accent)
                    : null,
                onTap: () {
                  appSettings.setTextSize(size);
                  Navigator.of(sheet).pop();
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _rateApp(BuildContext context) async {
    var stars = appSettings.rating ?? 0;
    final result = await showDialog<int>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Rate the App'),
          content: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  onPressed: () => setState(() => stars = i),
                  icon: Icon(
                    i <= stars ? Icons.star : Icons.star_border,
                    color: AppColors.gold,
                    size: 32,
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: stars == 0
                  ? null
                  : () => Navigator.of(dialog).pop(stars),
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
    if (result == null || !context.mounted) return;
    await appSettings.setRating(result);
    if (context.mounted) {
      showSnack(context, 'Thank you for rating us $result/5');
    }
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => const _DeleteAccountDialog(),
    );
    if (ok != true) return;
    // The account is deleted on the server first; only then is the phone
    // cleared. If it fails the member can try again.
    try {
      if (appAuth.token != null) {
        await ApiService.deleteJson('/account', token: appAuth.token);
      }
    } catch (_) {
      if (context.mounted) {
        showSnack(context, 'Could not delete the account. Check the internet and try again.');
      }
      return;
    }
    try {
      await appAuth.signOut();
    } catch (_) {
      // The account is already gone from the server.
    }
    await appProfile.clear();
    await appSettings.reset();
    savedArticles.clear();
    appNotifications.clearAll();
    if (context.mounted) _goToLogin(context);
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Do you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: const Text(
              'Logout',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await appAuth.signOut();
    if (context.mounted) _goToLogin(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: plainAppBar('Settings'),
      body: ListenableBuilder(
        listenable: Listenable.merge([appSettings, appProfile, appAlarm]),
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
          children: [
            _Section(
              title: 'Account',
              children: [
                _Tile(
                  icon: Icons.person_outline,
                  title: 'Edit Profile',
                  subtitle: appProfile.displayName,
                  onTap: () => _open(context, const EditProfileScreen()),
                ),
                _Tile(
                  icon: Icons.phone_android,
                  title: 'Phone Number',
                  subtitle: appProfile.phone.isEmpty
                      ? 'Not set'
                      : '+91 ${appProfile.phone}',
                  onTap: () => _open(context, const ChangePhoneScreen()),
                ),
                _Tile(
                  icon: Icons.lock_outline,
                  title: appProfile.hasPassword
                      ? 'Change Password'
                      : 'Set Password',
                  onTap: () => _open(context, const ChangePasswordScreen()),
                ),
                _Tile(
                  icon: Icons.card_membership,
                  title: 'Membership',
                  subtitle: 'Active till 16 Oct 2027',
                  onTap: () => _open(context, const MembershipScreen()),
                ),
              ],
            ),
            _Section(
              title: 'Notifications',
              children: [
                _SwitchTile(
                  icon: Icons.notifications_none,
                  title: 'Push Notifications',
                  value: appSettings.pushNotifications,
                  onChanged: (on) async {
                    final allowed = await appPush.setEnabled(on);
                    if (on && !allowed && context.mounted) {
                      showSnack(
                        context,
                        'Turn on notifications for this app in phone settings',
                      );
                      await appPush.openNotificationSettings();
                    }
                  },
                ),
                const _PhoneNotificationsTile(),
                _Tile(
                  icon: Icons.battery_charging_full,
                  title: 'Keep notifications working',
                  subtitle: 'Set battery to Unrestricted, so messages arrive when the app is closed',
                  onTap: () => _batteryTip(context),
                ),
                _SwitchTile(
                  icon: Icons.videocam_outlined,
                  title: 'Live Session Reminders',
                  value: appSettings.sessionReminders,
                  onChanged: appSettings.setSessionReminders,
                ),
                _SwitchTile(
                  icon: Icons.alarm,
                  title: 'Class Reminder (Mon-Sat, 4:50 AM)',
                  value: appAlarm.classReminder,
                  onChanged: appAlarm.setClassReminder,
                ),
                _SwitchTile(
                  icon: Icons.event_outlined,
                  title: 'Event Reminders',
                  value: appSettings.eventReminders,
                  onChanged: (on) {
                    appSettings.setEventReminders(on);
                    appAlarm.applyEventReminders(on);
                  },
                ),
                _SwitchTile(
                  icon: Icons.mail_outline,
                  title: 'Email Updates',
                  value: appSettings.emailUpdates,
                  onChanged: appSettings.setEmailUpdates,
                ),
              ],
            ),
            _Section(
              title: 'Preferences',
              children: [
                _Tile(
                  icon: Icons.text_fields,
                  title: 'Text Size',
                  subtitle: tr(appSettings.textSize.label),
                  onTap: () => _pickTextSize(context),
                ),
                _Tile(
                  icon: Icons.language,
                  title: 'Language',
                  subtitle: appLanguage.language.nativeName,
                  onTap: () => pickLanguage(context),
                ),
              ],
            ),
            _Section(
              title: 'Privacy & Security',
              children: [
                _Tile(
                  icon: Icons.privacy_tip_outlined,
                  title: 'Privacy Policy',
                  onTap: () async {
                    // The public web page; the text in the app is the fallback.
                    final opened = await LinkService.open(
                      '${ApiService.siteUrl}/privacy',
                    ).catchError((_) => false);
                    if (!opened && context.mounted) {
                      _open(
                        context,
                        const LegalScreen(
                          title: 'Privacy Policy',
                          text: privacyPolicyText,
                        ),
                      );
                    }
                  },
                ),
                _Tile(
                  icon: Icons.description_outlined,
                  title: 'Terms & Conditions',
                  onTap: () => _open(
                    context,
                    const LegalScreen(
                      title: 'Terms & Conditions',
                      text: termsText,
                    ),
                  ),
                ),
                _Tile(
                  icon: Icons.delete_outline,
                  title: 'Delete Account',
                  color: Colors.redAccent,
                  onTap: () => _deleteAccount(context),
                ),
              ],
            ),
            _Section(
              title: 'Support',
              children: [
                _Tile(
                  icon: Icons.help_outline,
                  title: 'Help & FAQ',
                  onTap: () => _open(context, const FaqScreen()),
                ),
                _Tile(
                  icon: Icons.support_agent,
                  title: 'Contact Us',
                  onTap: () => _open(context, const ContactScreen()),
                ),
                _Tile(
                  icon: Icons.star_outline,
                  title: 'Rate the App',
                  subtitle: appSettings.rating == null
                      ? null
                      : 'Your rating: ${appSettings.rating}/5',
                  onTap: () => _rateApp(context),
                ),
              ],
            ),
            _Section(
              title: 'About',
              children: [
                _Tile(
                  icon: Icons.info_outline,
                  title: 'Aanandha Sanjeevanam Foundation',
                  subtitle: 'Version $appVersion',
                  onTap: () => _showAbout(context),
                ),
              ],
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => _confirmLogout(context),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                foregroundColor: Colors.redAccent,
                side: const BorderSide(color: Colors.redAccent),
              ),
              icon: const Icon(Icons.logout),
              label: const Text('Logout'),
            ),
          ],
        ),
      ),
    );
  }
}

/// The About box. Its "View licenses" page is opened here, with the plain
/// (no green) title bar, since the built-in page would use the green one.
void _showAbout(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: const Text('Aanandha Sanjeevanam'),
      content: const Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Version $appVersion'),
          SizedBox(height: 8),
          Text('Aanandha Sanjeevanam Foundation'),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => Theme(
                data: Theme.of(context).copyWith(
                  scaffoldBackgroundColor: AppColors.cream,
                  appBarTheme: Theme.of(context).appBarTheme.copyWith(
                    backgroundColor: AppColors.cream,
                    foregroundColor: AppColors.accentDark,
                    systemOverlayStyle: AppColors.overlay,
                    shape: const RoundedRectangleBorder(),
                    titleTextStyle: TextStyle(
                      fontFamily: AppFonts.heading,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accentDark,
                    ),
                  ),
                ),
                child: const LicensePage(
                  applicationName: 'Aanandha Sanjeevanam',
                  applicationVersion: appVersion,
                  applicationLegalese: 'Aanandha Sanjeevanam Foundation',
                ),
              ),
            ),
          ),
          child: const Text('View licenses'),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialog).pop(),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

class _SheetTitle extends StatelessWidget {
  const _SheetTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Text(
        tr(text),
        style: TextStyle(
          fontFamily: AppFonts.heading,
          fontSize: 18,
          color: AppColors.text,
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text(
              tr(title),
              style: TextStyle(
                fontFamily: AppFonts.heading,
                fontSize: 15,
                color: AppColors.accent,
              ),
            ),
          ),
          SoftCard(
            padding: EdgeInsets.zero,
            child: Column(children: children),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  _Tile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    Color? color,
  }) : _color = color;

  final IconData icon;
  final String title;
  final String? subtitle;
  Color get color => _color ?? AppColors.accent;
  final Color? _color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(
        tr(title),
        style: TextStyle(color: color == AppColors.accent ? null : color),
      ),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: Icon(Icons.chevron_right, color: AppColors.muted),
      onTap: onTap,
    );
  }
}

/// Shows whether the phone lets the app show notifications, and opens the
/// phone's notification settings. It checks again when the member comes back.
class _PhoneNotificationsTile extends StatefulWidget {
  const _PhoneNotificationsTile();

  @override
  State<_PhoneNotificationsTile> createState() =>
      _PhoneNotificationsTileState();
}

class _PhoneNotificationsTileState extends State<_PhoneNotificationsTile>
    with WidgetsBindingObserver {
  bool? _allowed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    final ok = await appPush.allowed();
    if (mounted) setState(() => _allowed = ok);
  }

  Future<void> _tap() async {
    // First ask with the phone's popup; if it is blocked, open its settings.
    if (_allowed != true && await appPush.askPermission()) {
      await _check();
      return;
    }
    await appPush.openNotificationSettings();
  }

  @override
  Widget build(BuildContext context) {
    final allowed = _allowed;
    return _Tile(
      icon: allowed == false
          ? Icons.notifications_off_outlined
          : Icons.notifications_active_outlined,
      title: 'Allow notifications on this phone',
      subtitle: allowed == null
          ? 'Checking...'
          : allowed
          ? 'Allowed'
          : 'Not allowed. Tap to allow',
      color: allowed == false ? Colors.red : AppColors.green,
      onTap: _tap,
    );
  }
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      secondary: Icon(icon, color: AppColors.accent),
      title: Text(title),
      value: value,
      onChanged: onChanged,
    );
  }
}

/// Asks the member to type DELETE before the account is removed.
class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Delete Account'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'This permanently deletes your account and its data from our server and this device. '
            'Type DELETE to confirm.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(hintText: tr('DELETE')),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _controller.text.trim() == 'DELETE'
              ? () => Navigator.of(context).pop(true)
              : null,
          child: const Text(
            'Delete',
            style: TextStyle(color: Colors.redAccent),
          ),
        ),
      ],
    );
  }
}
