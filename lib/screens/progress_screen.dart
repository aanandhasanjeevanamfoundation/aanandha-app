import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../widgets/app_text.dart';

import '../data/mock_data.dart';
import '../services/rewards_service.dart';
import '../theme/app_theme.dart';
import '../widgets/design.dart';
import '../widgets/ui.dart';

/// Everything about the member's progress in one place: percentages, the days
/// the class was attended, the 600 coin goal for a free program, and every
/// coin that was added or spent, with its date.
class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// "Wed, 28 Oct  ·  5:12 AM".
  static String when(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final m = t.minute.toString().padLeft(2, '0');
    return '${_days[t.weekday - 1]}, ${t.day} ${_months[t.month - 1]}'
        '  ·  $h:$m ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Progress'),
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.text,
        shape: const RoundedRectangleBorder(),
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        titleTextStyle: const TextStyle(
          fontFamily: AppFonts.heading,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.text,
        ),
      ),
      body: ListenableBuilder(
        listenable: appRewards,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            _hero(),
            const SizedBox(height: 16),
            _percentRow(),
            const SizedBox(height: 26),
            const SectionHeader('Attendance'),
            _calendar(),
            const SizedBox(height: 26),
            const SectionHeader('Free program with coins'),
            _redeem(context),
            const SizedBox(height: 26),
            const SectionHeader('Coin history'),
            _history(),
            const SizedBox(height: 26),
            const SectionHeader('How to earn coins'),
            _howToEarn(),
          ],
        ),
      ),
    );
  }

  // ---- Top summary ------------------------------------------------------

  /// A big ring that shows how far the coins are to the free program, with
  /// the three main numbers under it.
  Widget _hero() {
    final today = appRewards.coinsToday;
    final coins = appRewards.coins;
    final need = AppRewards.redeemCoins;
    final fraction = (coins / need).clamp(0.0, 1.0);

    Widget stat(IconData icon, String value, String label) => Expanded(
      child: Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: const BoxDecoration(
              color: AppColors.mint,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 22, color: AppColors.green),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.greenDark,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        children: [
          SizedBox(
            width: 190,
            height: 190,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: fraction,
                    strokeWidth: 16,
                    strokeCap: StrokeCap.round,
                    backgroundColor: AppColors.mint,
                    color: AppColors.green,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      LucideIcons.coins,
                      size: 26,
                      color: AppColors.green,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$coins',
                      style: const TextStyle(
                        fontFamily: AppFonts.heading,
                        fontSize: 46,
                        height: 1.05,
                        fontWeight: FontWeight.w800,
                        color: AppColors.greenDark,
                      ),
                    ),
                    Text(
                      today > 0 ? 'coins  ·  +$today today' : 'coins',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            coins >= need
                ? 'You can join a paid program free'
                : '${need - coins} more coins to join a paid program free',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 20),
          const Divider(height: 1),
          const SizedBox(height: 18),
          Row(
            children: [
              stat(
                LucideIcons.flame,
                '${appRewards.currentStreak}',
                'Day streak',
              ),
              stat(
                LucideIcons.video,
                '${appRewards.classesAttended}',
                'Classes',
              ),
              stat(
                LucideIcons.bookOpen,
                '${appRewards.registered.length}',
                'Programs',
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---- Percentages ------------------------------------------------------

  Widget _percentRow() {
    final goal = AppRewards.weeklyGoal;
    final week = appRewards.weekAttendance().where((d) => d).length;
    Widget ring(String label, double value) {
      final pct = (value.clamp(0.0, 1.0) * 100).round();
      return Expanded(
        child: RoundCard(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          child: Column(
            children: [
              SizedBox(
                width: 68,
                height: 68,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: value.clamp(0.0, 1.0),
                        strokeWidth: 7,
                        strokeCap: StrokeCap.round,
                        backgroundColor: AppColors.mint,
                        color: AppColors.green,
                      ),
                    ),
                    Text(
                      '$pct%',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
        ),
      );
    }

    return Row(
      children: [
        ring(
          'Streak\n${appRewards.currentStreak} of $goal days',
          appRewards.currentStreak / goal,
        ),
        const SizedBox(width: 10),
        ring('This week\n$week of $goal classes', week / goal),
        const SizedBox(width: 10),
        ring('Last 30 days\nattendance', appRewards.attendanceShare()),
      ],
    );
  }

  // ---- Attendance calendar ----------------------------------------------

  Widget _calendar() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    const letters = ['M', 'T', 'W', 'T', 'F', 'S'];

    Widget cell(DateTime d) {
      final attended = appRewards.attendedOn(d);
      final isToday = d == today;
      final future = d.isAfter(today);
      return Expanded(
        child: Center(
          child: Container(
            width: 36,
            height: 36,
            margin: const EdgeInsets.symmetric(vertical: 4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: attended ? AppColors.green : Colors.transparent,
              border: Border.all(
                color: attended
                    ? AppColors.green
                    : isToday
                    ? AppColors.green
                    : AppColors.border,
                width: isToday && !attended ? 2 : 1,
              ),
            ),
            child: attended
                ? const Icon(LucideIcons.check, color: Colors.white, size: 19)
                : Text(
                    '${d.day}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
                      color: future ? AppColors.border : AppColors.muted,
                    ),
                  ),
          ),
        ),
      );
    }

    Widget legend(Widget dot, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        dot,
        const SizedBox(width: 6),
        Text(
          text,
          style: const TextStyle(fontSize: 12, color: AppColors.muted),
        ),
      ],
    );

    return RoundCard(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
      child: Column(
        children: [
          Row(
            children: [
              for (final l in letters)
                Expanded(
                  child: Center(
                    child: Text(
                      l,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          // The last five weeks, this week at the bottom.
          for (var w = 4; w >= 0; w--)
            Row(
              children: [
                for (var i = 0; i < 6; i++)
                  cell(
                    monday
                        .subtract(Duration(days: w * 7))
                        .add(Duration(days: i)),
                  ),
              ],
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              legend(
                const CircleAvatar(
                  radius: 7,
                  backgroundColor: AppColors.green,
                  child: Icon(LucideIcons.check, size: 9, color: Colors.white),
                ),
                'Attended',
              ),
              legend(
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.green, width: 2),
                  ),
                ),
                'Today',
              ),
              legend(
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.border),
                  ),
                ),
                'Missed',
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---- 600 coins for a paid program -------------------------------------

  Widget _redeem(BuildContext context) {
    const goal = AppRewards.redeemCoins;
    final coins = appRewards.coins;
    final value = (coins / goal).clamp(0.0, 1.0);
    final more = (goal - coins).clamp(0, goal);

    Future<void> use(ProgramItem p) async {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Join with coins?'),
          content: Text(
            'Use $goal coins to join "${p.title}" without paying ₹${p.price}. '
            'You will have ${coins - goal} coins left.',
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
      final done = appRewards.redeemProgram(p.title);
      showSnack(
        context,
        done
            ? 'You joined ${p.title}. $goal coins used.'
            : 'Could not join now',
      );
    }

    return RoundCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.coins, color: AppColors.green),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$coins / $goal coins',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
              ),
              Text(
                '${(value * 100).round()}%',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 8,
              backgroundColor: AppColors.mint,
              color: AppColors.green,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            appRewards.canRedeem
                ? 'You have enough coins. Pick a paid program below to join it free.'
                : 'Earn $more more coins to join a paid program for free.',
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          for (final p in programs)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.text,
                          ),
                        ),
                        Text(
                          '${p.weeks} weeks  ·  ₹${p.price}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (appRewards.isRegistered(p.title))
                    const Text(
                      'Registered ✓',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.green,
                      ),
                    )
                  else
                    FilledButton(
                      onPressed: appRewards.canRedeem ? () => use(p) : null,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 38),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      child: Text('Use ${AppRewards.redeemCoins} coins'),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ---- Coin history -----------------------------------------------------

  Widget _history() {
    final items = appRewards.history;
    if (items.isEmpty) {
      return const RoundCard(
        child: Text(
          'No coins yet. Attend the daily class to earn your first coins.',
          style: TextStyle(color: AppColors.muted),
        ),
      );
    }
    return RoundCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: items[i].points >= 0
                        ? AppColors.mint
                        : AppColors.liveTint,
                    child: Icon(
                      items[i].points >= 0
                          ? LucideIcons.plus
                          : LucideIcons.minus,
                      size: 18,
                      color: items[i].points >= 0
                          ? AppColors.greenDark
                          : AppColors.live,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          items[i].label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.text,
                          ),
                        ),
                        Text(
                          when(items[i].time),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${items[i].points >= 0 ? '+' : ''}${items[i].points}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: items[i].points >= 0
                          ? AppColors.greenDark
                          : AppColors.live,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ---- How to earn ------------------------------------------------------

  Widget _howToEarn() {
    return RoundCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 8, bottom: 4),
            child: Text(
              'Each activity earns coins once a day, and you can earn at most 10 coins a day. '
              'Follow every day for 2 months to reach 600 coins.',
              style: TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ),
          for (final t in rewardTasks)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                appRewards.isDone(t.id)
                    ? LucideIcons.circleCheck
                    : LucideIcons.circle,
                color: AppColors.green,
              ),
              title: Text(t.label.replaceAll('\n', ' ')),
              trailing: Text(
                '+${t.points}',
                style: const TextStyle(
                  color: AppColors.greenDark,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
