import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart' hide Text;

import '../services/language_service.dart';
import '../widgets/app_text.dart';

import '../config/hero_images.dart';
import '../services/auth_service.dart';
import '../services/community_service.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';
import '../widgets/design.dart';
import '../widgets/group_avatar.dart';
import '../widgets/hero_slider.dart';
import '../widgets/ui.dart';
import '../widgets/server_dialog.dart';
import 'community_chat.dart';
import 'community_settings_screen.dart';
import 'create_community_screen.dart';
import 'login_screen.dart';

/// The group chats: the communities you created or were added to.
class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  List<CommunityInfo> _communities = [];
  var _loaded = false;
  var _isAdmin = false;

  /// True when the server could not be reached on the last try.
  var _offline = false;
  Timer? _timer;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 6), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final token = appAuth.token;
    if (token == null) {
      if (mounted) setState(() => _loaded = true);
      return;
    }
    try {
      final communities = await CommunityService.mine();
      final admin = await CommunityService.isAdmin();
      if (!mounted) return;
      setState(() {
        _loaded = true;
        _offline = false;
        _isAdmin = admin;
        _communities = communities;
      });
      // Share this member's profile picture with the other members (does
      // nothing when the server already has it).
      appProfile.syncPhotoIfNeeded();
    } catch (_) {
      // The reason is already in the server log; show a clear message.
      if (mounted) {
        setState(() {
          _loaded = true;
          _offline = true;
        });
      }
    }
  }

  Future<void> _openCommunity(CommunityInfo c) async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => communityChat(c)));
    _load();
  }

  Future<void> _create() async {
    if (appAuth.token == null) {
      await askLoginForChat(context);
      return;
    }
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const CreateCommunityScreen()));
    _load();
  }

  /// "Connect with Our Family" banner at the top of the page, with a Join
  /// button. A member who is not logged in is asked to login first; a member
  /// who is in a community goes straight into it.
  /// The "Connect with Our Family" banner. It slides by itself through
  /// a few pages, and can be swiped. Edit the list to change the pages.
  Widget _banner() {
    return HeroSlider(
      height: 190,
      children: [
        _bannerPage(
          0,
          'COMMUNITY',
          'Connect with\nOur Family',
          'Join now',
          _join,
        ),
        _bannerPage(
          1,
          'TOGETHER',
          'Grow with\nOur Community',
          'Open chats',
          _join,
        ),
        _bannerPage(
          2,
          'PEACE',
          'Share Yoga &\nHealthy Living',
          'Join now',
          _join,
        ),
      ],
    );
  }

  Widget _bannerPage(
    int index,
    String label,
    String title,
    String button,
    VoidCallback onTap,
  ) {
    final url = communityImages[index % communityImages.length];
    // The picture fills the whole banner. A flat dark green layer on top keeps
    // the white text easy to read.
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        color: AppColors.greenDark,
        borderRadius: BorderRadius.circular(30),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Mudra picture (no background) on the right, text on the left.
          Padding(
            padding: const EdgeInsets.only(top: 8, right: 8),
            child: Image.asset(
              url,
              fit: BoxFit.contain,
              alignment: Alignment.bottomRight,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
            // Shrinks a little on a short screen or with large text, so the
            // banner text never overflows.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11,
                      letterSpacing: 1.4,
                      fontWeight: FontWeight.w800,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: AppFonts.heading,
                      fontSize: 26,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 14),
                  GestureDetector(
                    onTap: onTap,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: Text(
                        button,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accentDark,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _join() async {
    if (appAuth.token == null) {
      await askLoginForChat(context);
      return;
    }
    if (_communities.isNotEmpty) {
      await _openCommunity(_communities.first);
      return;
    }
    if (!mounted) return;
    showSnack(
      context,
      _isAdmin ? 'Create a community with the New community button.' : 'You will be added to a community by the team. Please check back soon.',
    );
  }

  bool _match(String text) {
    final q = _search.text.trim().toLowerCase();
    return q.isEmpty || text.toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      // No green bar: the page colour with a big dark green title.
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        foregroundColor: AppColors.accentDark,
        systemOverlayStyle: AppColors.overlay,
        centerTitle: false,
        shape: const RoundedRectangleBorder(),
        actions: [
          // Community settings: chat background, photo, colours, text size.
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const CommunitySettingsScreen(),
              ),
            ),
          ),
          const SizedBox(width: 6),
        ],
        title: Text(
          'Community',
          style: TextStyle(
            fontFamily: AppFonts.heading,
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: AppColors.accentDark,
          ),
        ),
      ),
      floatingActionButton: !_isAdmin
          ? null
          // Above the floating menu bar, which covers the bottom of the page.
          : Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.paddingOf(context).bottom,
              ),
              child: FloatingActionButton.extended(
                onPressed: _create,
                elevation: 0,
                focusElevation: 0,
                hoverElevation: 0,
                highlightElevation: 0,
                backgroundColor: AppColors.greenDark,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.group_add),
                label: const Text('New community'),
              ),
            ),
      body: _body(),
    );
  }

  Widget _body() {
    if (appAuth.token == null) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _banner(),
          const SizedBox(height: 24),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Login to join your community group chats.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: AppColors.muted),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () => askLoginForChat(context),
                child: const Text('Login'),
              ),
            ],
          ),
        ],
      );
    }
    if (_offline && _communities.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off, size: 48, color: AppColors.muted),
              const SizedBox(height: 12),
              Text(
                'Cannot connect to the server.\nCheck your internet and try '
                'again.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: AppColors.muted),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('Try again'),
              ),
              // For testing with a PC server: members never see it.
              if (kDebugMode)
                TextButton.icon(
                  onPressed: () async {
                    final changed = await showServerDialog(context);
                    if (changed && mounted) _load();
                  },
                  icon: const Icon(Icons.dns_outlined),
                  label: const Text('Server address'),
                ),
            ],
          ),
        ),
      );
    }

    final communities = [
      for (final c in _communities)
        if (_match(c.name)) c,
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
          child: TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: tr('Search communities'),
              prefixIcon: const Icon(Icons.search),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
              ),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                14,
                10,
                14,
                navBarClearance(context),
              ),
              children: [
                _banner(),
                const SizedBox(height: 32),
                const SectionHeader('My communities'),
                if (_loaded && _communities.isEmpty)
                  RoundCard(
                    shadow: false,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        IconBadge(icon: Icons.groups, size: 54),
                        const SizedBox(height: 10),
                        Text(
                          // Only an admin can create one, so others are not told to.
                          _isAdmin
                              ? 'You are not in a community yet.\nCreate one and '
                                    'add the members you want.'
                              : 'You will be added to a community by the team. '
                                    'Please check back soon.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.muted),
                        ),
                        const SizedBox(height: 12),
                        if (_isAdmin)
                          FilledButton.icon(
                            onPressed: _create,
                            icon: const Icon(Icons.group_add),
                            label: const Text('Create a community'),
                          ),
                      ],
                    ),
                  )
                else if (communities.isEmpty && _search.text.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text(
                      'No community with that name.',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  ),
                for (final c in communities) ...[
                  _communityCard(c),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _communityCard(CommunityInfo c) {
    final hasChat = (c.lastText ?? '').isNotEmpty;
    return RoundCard(
      shadow: false,
      onTap: () => _openCommunity(c),
      child: Row(
        children: [
          GroupAvatar(imageUrl: c.imageUrl, size: 50),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        c.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                    if (c.isOwner) ...[
                      const SizedBox(width: 6),
                      Text(
                        'Owner',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppColors.accent,
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  hasChat
                      ? '${c.lastSender ?? 'Member'}: ${c.lastText}'
                      : '${c.members} members'
                            '${c.description.isEmpty ? '' : '  ·  ${c.description}'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, color: AppColors.muted),
                ),
              ],
            ),
          ),
          Text(
            chatTime(c.lastAt),
            style: TextStyle(fontSize: 12.5, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

/// "12:30 PM" for today, "27/10" for earlier days.
String chatTime(DateTime? t) {
  if (t == null) return '';
  final now = DateTime.now();
  final today = t.year == now.year && t.month == now.month && t.day == now.day;
  if (!today) return '${t.day}/${t.month}';
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '$h:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
}

/// The chat needs a signed-in member. Offers the Login page (the member's
/// earlier local sign in has no server login yet).
Future<void> askLoginForChat(BuildContext context) async {
  final go = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: const Text('Login to chat'),
      content: const Text(
        'Please login with your email and password to join the chats.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialog).pop(false),
          child: const Text('Not now'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialog).pop(true),
          child: const Text('Login'),
        ),
      ],
    ),
  );
  if (go != true || !context.mounted) return;
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const LoginScreen()),
    (_) => false,
  );
}
