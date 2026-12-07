import 'package:flutter/material.dart' hide Text;

import '../widgets/app_text.dart';

import '../data/mock_data.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/rewards_service.dart';
import '../services/zoom_service.dart';
import '../theme/app_theme.dart';
import '../widgets/program_image.dart';
import '../widgets/ui.dart';
import 'program_register_screen.dart';

/// One program in full: photo, the key facts, what it is and how to join.
/// The Register button opens the existing three step registration. Once
/// registered, it becomes Join Class and opens the program's Zoom meeting.
class ProgramDetailScreen extends StatelessWidget {
  const ProgramDetailScreen({super.key, required this.program});

  final ProgramItem program;

  void _register(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProgramRegisterScreen(program: program),
      ),
    );
  }

  /// The link is kept on the server and only a registered member gets it.
  Future<void> _joinClass(BuildContext context) async {
    String? message;
    try {
      final r = await ApiService.getJson(
        '/program-link?program=${Uri.encodeQueryComponent(program.title)}',
        token: appAuth.token,
      );
      if (!context.mounted) return;
      message = await ZoomService.join(context, r['zoomUrl'] as String);
    } on ApiException catch (e) {
      message = e.message;
    }
    if (message != null && context.mounted) showSnack(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final p = program;
    return ListenableBuilder(
      listenable: appRewards,
      builder: (context, _) {
        final done = appRewards.isRegistered(p.title);
        return Scaffold(
          backgroundColor: AppColors.cream,
          body: DefaultTabController(
            length: 2,
            child: NestedScrollView(
              headerSliverBuilder: (context, _) => [
                SliverToBoxAdapter(child: _photo(context)),
                SliverToBoxAdapter(child: _title()),
                const SliverPersistentHeader(pinned: true, delegate: _Tabs()),
              ],
              body: TabBarView(children: [_about(), _how()]),
            ),
          ),
          bottomNavigationBar: _bottomBar(context, done),
        );
      },
    );
  }

  Widget _photo(BuildContext context) {
    Widget round(IconData icon, VoidCallback? onTap) => InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: AppColors.softShadow,
        ),
        child: Icon(icon, size: 20, color: AppColors.green),
      ),
    );
    // Soft gradient header with a big round picture and round buttons, like
    // the detail page of the reference design.
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(44)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 26),
          child: Column(
            children: [
              Row(
                children: [
                  round(
                    Icons.arrow_back_ios_new,
                    () => Navigator.of(context).pop(),
                  ),
                  const Spacer(),
                  round(Icons.bookmark_border, null),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                width: 220,
                height: 220,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.7),
                  shape: BoxShape.circle,
                  boxShadow: AppColors.softShadow,
                ),
                child: ClipOval(
                  child: ProgramImage(
                    program: program,
                    height: 208,
                    radius: 0,
                    iconSize: 64,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _title() {
    final p = program;
    final done = appRewards.isRegistered(p.title);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            p.title,
            style: const TextStyle(
              fontSize: 24,
              height: 1.25,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.spa_outlined,
                size: 16,
                color: AppColors.greenLight,
              ),
              const SizedBox(width: 6),
              Text(
                '${p.level} level',
                style: const TextStyle(fontSize: 13.5, color: AppColors.muted),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1),
          ),
          const Text(
            'Program details',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _fact(
                Icons.calendar_today_outlined,
                'Period',
                '${p.weeks} weeks',
              ),
              _fact(Icons.signal_cellular_alt, 'Level', p.level),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _fact(Icons.currency_rupee, 'Fee', '₹${p.price}'),
              _fact(
                done ? Icons.check_circle_outline : Icons.how_to_reg_outlined,
                'Registration',
                done ? 'Registered' : 'Open',
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// A round mint icon with a small label and a bold value beside it.
  Widget _fact(IconData icon, String label, String value) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: AppColors.softShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                color: AppColors.mint,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 20, color: AppColors.green),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.muted,
                    ),
                  ),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _about() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        const Text(
          'Description',
          style: TextStyle(
            fontFamily: AppFonts.heading,
            fontSize: 18,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          program.about.isEmpty
              ? 'Details for this program will be added soon.'
              : program.about,
          style: const TextStyle(
            fontSize: 15,
            height: 1.5,
            color: AppColors.muted,
          ),
        ),
      ],
    );
  }

  Widget _how() {
    const steps = [
      (
        Icons.edit_note,
        'Your details',
        'Confirm your name, phone number and email.',
      ),
      (
        Icons.payments_outlined,
        'Review and pay',
        'Pay the program fee securely with Razorpay.',
      ),
      (
        Icons.check_circle_outline,
        'You are registered',
        'The program appears in your upcoming events.',
      ),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        for (var i = 0; i < steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.green,
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        steps[i].$2,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        steps[i].$3,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _bottomBar(BuildContext context, bool done) {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(34),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 10, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total price',
                        style: TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                      Text(
                        '₹${program.price}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: FilledButton(
                      onPressed: () =>
                          done ? _joinClass(context) : _register(context),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.green,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(54),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(26),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            done ? 'Join Class' : 'Register Now',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Icon(
                            done ? Icons.videocam : Icons.arrow_forward,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (!done) _coinsOption(context),
            ],
          ),
        ),
      ),
    );
  }

  /// Pay with ${AppRewards.redeemCoins} coins instead of the fee, or show how far
  /// the member is from that.
  Widget _coinsOption(BuildContext context) {
    const need = AppRewards.redeemCoins;
    final coins = appRewards.coins;
    if (coins < need) {
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(
          children: [
            const Icon(Icons.monetization_on, size: 18, color: AppColors.green),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Earn $need coins to join free  ·  you have $coins '
                '(${(coins * 100 / need).round()}%)',
                style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
              ),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: OutlinedButton.icon(
        onPressed: () => _useCoins(context),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(46),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
          ),
        ),
        icon: const Icon(Icons.monetization_on, size: 18),
        label: Text('Join free with $need coins  (you have $coins)'),
      ),
    );
  }

  Future<void> _useCoins(BuildContext context) async {
    const need = AppRewards.redeemCoins;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Join with coins?'),
        content: Text(
          'Use $need coins to join "${program.title}" without paying '
          '₹${program.price}. You will have ${appRewards.coins - need} coins left.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Use coins'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final done = appRewards.redeemProgram(program.title);
    showSnack(
      context,
      done
          ? 'You joined ${program.title}. $need coins used.'
          : 'Could not join now',
    );
  }
}

/// The About / How it works tab bar, pinned under the title.
class _Tabs extends SliverPersistentHeaderDelegate {
  const _Tabs();

  @override
  double get minExtent => 48;

  @override
  double get maxExtent => 48;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return const ColoredBox(
      color: AppColors.cream,
      child: TabBar(
        labelColor: AppColors.green,
        unselectedLabelColor: AppColors.muted,
        indicatorColor: AppColors.green,
        dividerColor: AppColors.border,
        labelStyle: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        tabs: [
          Tab(text: 'About'),
          Tab(text: 'How it works'),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _Tabs oldDelegate) => false;
}
