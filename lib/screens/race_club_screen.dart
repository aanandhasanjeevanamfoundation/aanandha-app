import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:share_plus/share_plus.dart';

import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/rewards_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_text.dart';
import '../widgets/journey_map.dart';
import '../widgets/plain_app_bar.dart';
import '../widgets/ui.dart';

/// The Race Club: every member runs on their own lane, and the more coins a
/// member has, the further they run. Tap another runner to gift coins.
class RaceClubScreen extends StatefulWidget {
  const RaceClubScreen({super.key});

  @override
  State<RaceClubScreen> createState() => _RaceClubScreenState();
}

class _Runner {
  _Runner(this.id, this.name, this.coins, this.days);
  final int id;
  final String name;
  final int coins;

  /// Journey days the member has completed: how far they are on the road.
  final int days;
}

class _RaceClubScreenState extends State<RaceClubScreen> {
  List<_Runner> _runners = [];
  int _me = -1;
  int _coins = 0;
  int _leftToday = 0;
  bool _loading = true;
  String? _error;

  /// Changes on every reload, so the runners start again from the line.
  int _race = 0;

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    // Like a group: the ranking refreshes by itself, and again as soon as
    // the member earns coins, so the runners move without leaving the page.
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _refresh());
    appRewards.addListener(_onCoins);
  }

  @override
  void dispose() {
    _timer?.cancel();
    appRewards.removeListener(_onCoins);
    super.dispose();
  }

  int _lastOwn = appRewards.ownCoins;
  int _lastDays = appRewards.journeyProgress;

  void _onCoins() {
    // Only own coins count; gifts come back from the server. A new journey
    // day moves the runner too, so it refreshes the race as well.
    if (appRewards.ownCoins != _lastOwn ||
        appRewards.journeyProgress != _lastDays) {
      _refresh();
    }
  }

  /// Reloads the ranking without the spinner. Runners slide to new places.
  Future<void> _refresh() async {
    if (!mounted || _loading || _error != null) return;
    _lastOwn = appRewards.ownCoins;
    _lastDays = appRewards.journeyProgress;
    try {
      final r = await ApiService.postJson('/club', {
        'base': appRewards.ownCoins,
        'days': appRewards.journeyProgress,
      }, token: appAuth.token);
      if (mounted) setState(() => _take(r));
    } catch (_) {
      // Keep what is on the screen; the next round tries again.
    }
  }

  void _take(Map<String, dynamic> r) {
    final net = (r['net'] as num?)?.toInt() ?? 0;
    appRewards.applyClubNet(net);
    _me = (r['me'] as num).toInt();
    _coins = (r['coins'] as num?)?.toInt() ?? 0;
    _leftToday = (r['leftToday'] as num?)?.toInt() ?? 0;
    _runners = [
      for (final m in (r['members'] as List? ?? const []))
        _Runner(
          (m['id'] as num).toInt(),
          (m['name'] as String?)?.trim().isNotEmpty == true
              ? m['name'] as String
              : 'Member',
          (m['coins'] as num).toInt(),
          (m['days'] as num?)?.toInt() ?? 0,
        ),
    ];
    // The first place is the member furthest on the road; coins break a tie.
    _runners.sort((a, b) {
      final d = b.days.compareTo(a.days);
      if (d != 0) return d;
      final c = b.coins.compareTo(a.coins);
      return c != 0 ? c : a.id.compareTo(b.id);
    });
    // Start on the zone the member is heading for.
    if (_zone < 0) {
      final next = journeyStops.indexWhere(
        (s) => s.day > appRewards.journeyProgress,
      );
      _zone = next < 0 ? journeyStops.length - 1 : next;
    }
  }

  /// The zone (journey stop) the race is shown for.
  int _zone = -1;

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await ApiService.postJson('/club', {
        'base': appRewards.ownCoins,
        'days': appRewards.journeyProgress,
      }, token: appAuth.token);
      if (!mounted) return;
      setState(() {
        _take(r);
        _loading = false;
        _race++;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not reach the server. Check your internet.';
        _loading = false;
      });
    }
  }

  /// Tap on any runner (yourself too): who it is, the place, the coins, how far
  /// behind the leader, and a gift button for the others.
  void _showRunner(_Runner r, int rank, int top) {
    final mine = r.id == _me;
    final behind = (_runners.isEmpty ? 0 : _runners.first.days) - r.days;
    Widget tile(String value, String label) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.cream,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.accentDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(label, style: TextStyle(fontSize: 12.5, color: AppColors.muted)),
              ],
            ),
          ),
        );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      // full width so the card is never squeezed or cut off
      constraints: const BoxConstraints(maxWidth: double.infinity),
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: mine ? AppColors.greenDark : const Color(0xFF3F8FC4),
                child: Text(
                  r.name.isEmpty ? '?' : r.name.characters.first.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                mine ? '${r.name} (You)' : r.name,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.accentDark,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  tile('#$rank', 'Place'),
                  const SizedBox(width: 10),
                  tile('${r.days}', 'Day'),
                  const SizedBox(width: 10),
                  tile('${r.coins}', 'Coins'),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                rank == 1
                    ? 'Leading the race!'
                    : '$behind ${behind == 1 ? 'day' : 'days'} behind the leader',
                style: TextStyle(fontSize: 13.5, color: AppColors.muted),
              ),
              if (!mine) ...[
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.greenDark,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () {
                      Navigator.pop(sheet);
                      _gift(r);
                    },
                    icon: const Icon(Icons.card_giftcard_rounded),
                    label: const Text('Gift coins'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _gift(_Runner to) async {
    final max = _coins < _leftToday ? _coins : _leftToday;
    if (max < 1) {
      showSnack(
        context,
        _coins < 1
            ? 'You have no coins to send yet.'
            : 'You have sent your coins for today.',
      );
      return;
    }
    final coins = await showDialog<int>(
      context: context,
      builder: (_) => _GiftDialog(name: to.name, max: max),
    );
    if (coins == null || !mounted) return;
    try {
      final r = await ApiService.postJson('/club/gift', {
        'base': appRewards.ownCoins,
        'days': appRewards.journeyProgress,
        'to': to.id,
        'coins': coins,
      }, token: appAuth.token);
      if (!mounted) return;
      setState(() => _take(r));
      showSnack(context, 'Sent $coins ${coins == 1 ? 'coin' : 'coins'} to ${to.name}');
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } catch (_) {
      if (mounted) showSnack(context, 'Could not send. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: plainAppBar('Race Club'),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _errorView()
          : RefreshIndicator(onRefresh: _load, child: _body()),
    );
  }

  Widget _errorView() => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.cloud_off_rounded, size: 46, color: AppColors.muted),
          const SizedBox(height: 12),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: AppColors.text),
          ),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.greenDark,
              foregroundColor: Colors.white,
            ),
            onPressed: _load,
            child: const Text('Try again'),
          ),
        ],
      ),
    ),
  );

  Widget _body() {
    final top = _runners.fold<int>(1, (m, r) => r.coins > m ? r.coins : m);
    final myRank = _runners.indexWhere((r) => r.id == _me) + 1;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        _summary(myRank),
        const SizedBox(height: 12),
        _group(top),
        const SizedBox(height: 12),
        _zones(),
        const SizedBox(height: 10),
        _firstBanner(),
        const SizedBox(height: 12),
        _startButton(),
        const SizedBox(height: 14),
        if (_runners.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'No runners yet. Be the first on the track!',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted),
            ),
          ),
        for (var i = 0; i < _runners.length; i++)
          _laneRow(i + 1, _runners[i], top),
      ],
    );
  }

  /// One chip for every zone (a milestone of the journey). Each zone is its
  /// own race: who has run the furthest towards that day.
  Widget _zones() {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: journeyStops.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final s = journeyStops[i];
          final on = i == _zone;
          return ChoiceChip(
            selected: on,
            showCheckmark: false,
            avatar: Icon(s.icon, size: 18, color: on ? Colors.white : s.color),
            label: Text('Day ${s.day}'),
            labelStyle: TextStyle(
              fontWeight: FontWeight.w700,
              color: on ? Colors.white : AppColors.accentDark,
            ),
            selectedColor: s.color,
            onSelected: (_) => setState(() {
              _zone = i;
              _race++; // The runners run this zone from the line again.
            }),
          );
        },
      ),
    );
  }

  /// Who is first in the chosen zone: the member furthest on the road. Those
  /// who have reached the zone's day are marked as finished.
  Widget _firstBanner() {
    if (_zone < 0 || _zone >= journeyStops.length) {
      return const SizedBox.shrink();
    }
    final z = journeyStops[_zone];
    final lead = _runners.isEmpty ? null : _runners.first;
    final finished = _runners.where((r) => r.days >= z.day).length;
    final String text;
    if (lead == null || lead.days == 0) {
      text = 'No one has started this zone yet. Be the first!';
    } else if (lead.days >= z.day) {
      text = '${lead.name} is first. $finished reached Day ${z.day}.';
    } else {
      text = '${lead.name} is leading, Day ${lead.days} of ${z.day}.';
    }
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: z.color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: z.color.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Icon(z.icon, color: z.color, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Zone: ${z.title}',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.accentDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '👑 $text',
                  style: TextStyle(fontSize: 13.5, color: AppColors.text),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summary(int rank) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.greenDark,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        children: [
          const Icon(Icons.emoji_events_rounded, size: 44, color: Color(0xFFFFD257)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rank > 0 ? 'You are #$rank' : 'Join the race',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$_coins coins  |  can send $_leftToday more today',
                  style: const TextStyle(fontSize: 13, color: Colors.white70),
                ),
                const SizedBox(height: 2),
                // Day by day: each day of practice earns coins and moves the
                // runner forward.
                Text(
                  'Day ${appRewards.journeyProgress}  |  today +'
                  '${appRewards.coinsToday} of $dailyCoinLimit coins',
                  style: const TextStyle(fontSize: 13, color: Colors.white70),
                ),
                const SizedBox(height: 2),
                Text(
                  appRewards.raceJoinedToday
                      ? 'Daily race joined  |  +$raceJoinCoins coin earned'
                      : 'Run the race today to earn +$raceJoinCoins coin',
                  style: const TextStyle(fontSize: 13, color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Opens the phone's share sheet so the member can add friends to the club.
  Future<void> _invite() async {
    await SharePlus.instance.share(
      ShareParams(
        text:
            'Join me in the Race Club on the Aanandha Sanjeevanam app. '
            'Practise every day, earn coins and race with us!\n\n'
            'Download the app: https://aara-api.aanandhasanjeevanam.com/',
      ),
    );
  }

  /// The club as a group: its name, the number of members and a row of
  /// everyone in it. Tap a member to see them; "Invite" adds new friends.
  Widget _group(int top) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.groups_rounded, color: AppColors.accentDark),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Race Club group  |  ${_runners.length} '
                  '${_runners.length == 1 ? 'member' : 'members'}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.accentDark,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _invite,
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                label: const Text('Invite'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 46,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _runners.length + 1,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                if (i == _runners.length) {
                  // The last circle adds someone new.
                  return InkWell(
                    onTap: _invite,
                    customBorder: const CircleBorder(),
                    child: CircleAvatar(
                      radius: 23,
                      backgroundColor: AppColors.mint,
                      child: Icon(Icons.add_rounded, color: AppColors.accentDark),
                    ),
                  );
                }
                final r = _runners[i];
                final mine = r.id == _me;
                return InkWell(
                  onTap: () => _showRunner(r, i + 1, top),
                  customBorder: const CircleBorder(),
                  child: CircleAvatar(
                    radius: 23,
                    backgroundColor:
                        mine ? AppColors.greenDark : const Color(0xFF3F8FC4),
                    child: Text(
                      r.name.isEmpty ? '?' : r.name.characters.first.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// The race waits at the start line until the member starts it.
  bool _started = false;

  /// 3, 2, 1 before the runners leave the line; null when not counting.
  int? _count;

  /// "Race again" first shows today's tasks, because finishing all of them is
  /// what moves the runner a day further. Nothing is blocked: the race can
  /// always be run again from the sheet.
  Future<void> _onRaceTap() async {
    final left = rewardTasks.where((t) => !appRewards.isDone(t.id)).length;
    if (!_started || left == 0) {
      await _startRace();
      return;
    }
    final run = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: double.infinity),
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Today\'s tasks',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.accentDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${rewardTasks.length - left} of ${rewardTasks.length} done. '
                'Finish all four to move one day further in the race.',
                style: TextStyle(fontSize: 13.5, color: AppColors.muted),
              ),
              const SizedBox(height: 14),
              for (final t in rewardTasks)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Icon(
                        appRewards.isDone(t.id)
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: appRewards.isDone(t.id)
                            ? AppColors.greenDark
                            : AppColors.muted,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          t.label.replaceAll('\n', ' '),
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                      Text(
                        '+${t.points} coin',
                        style: TextStyle(fontSize: 13, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFE0A100),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(50),
                  ),
                  onPressed: () => Navigator.pop(sheet, true),
                  icon: const Icon(Icons.flag_rounded),
                  label: const Text('Race again'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (run == true && mounted) await _startRace();
  }

  Future<void> _startRace() async {
    if (_count != null) return;
    // "Race again": back to the line first.
    if (_started) {
      setState(() => _started = false);
      // Fresh coins and days from the server, so the new race shows the
      // value the member has now. After an error, try the full load again.
      if (_error != null) {
        await _load();
      } else {
        await _refresh();
      }
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (!mounted) return;
    }
    for (var n = 3; n >= 1; n--) {
      if (!mounted) return;
      setState(() => _count = n);
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    if (!mounted) return;
    setState(() {
      _count = null;
      _started = true;
    });
    // Running the daily race gives its coins once a day; the ranking then
    // refreshes by itself because the coins changed.
    final earned = appRewards.joinDailyRace();
    if (earned > 0 && mounted) {
      showSnack(
        context,
        'You joined today\'s race: +$earned ${earned == 1 ? 'coin' : 'coins'}',
      );
    }
  }

  Widget _startButton() {
    final counting = _count != null;
    return SizedBox(
      height: 54,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFFE0A100),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
        onPressed: counting ? null : _onRaceTap,
        icon: Icon(counting ? Icons.timer_rounded : Icons.flag_rounded),
        label: Text(
          counting
              ? 'Ready... $_count'
              : _started
              ? 'Race again'
              : 'Start the race',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }

  Widget _laneRow(int rank, _Runner r, int top) {
    final mine = r.id == _me;
    // At the start line until the race begins.
    // Everyone runs at least a little, so the race is seen even when nobody
    // has coins yet; more coins run further.
    final share = top > 0 ? r.coins / top : 0.0;
    final frac = _started ? (0.12 + 0.88 * share).clamp(0.0, 1.0) : 0.0;
    final color = mine ? AppColors.greenDark : const Color(0xFF3F8FC4);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: mine ? AppColors.mint : AppColors.card,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _showRunner(r, rank, top),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 30,
                      child: Text(
                        rank <= 3 ? ['🥇', '🥈', '🥉'][rank - 1] : '$rank',
                        style: TextStyle(
                          fontSize: rank <= 3 ? 20 : 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.accentDark,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        mine ? '${r.name} (You)' : r.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accentDark,
                        ),
                      ),
                    ),
                    Text(
                      '${r.coins} coins',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                    if (!mine) ...[
                      const SizedBox(width: 6),
                      Icon(Icons.card_giftcard_rounded, size: 18, color: AppColors.muted),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                _track(
                  frac,
                  color,
                  r.name.isEmpty ? '?' : r.name.characters.first.toUpperCase(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// One lane: the runner starts at the line and runs to its place.
  Widget _track(double frac, Color color, String initial) {
    return LayoutBuilder(
      builder: (context, c) {
        const runner = 30.0;
        return SizedBox(
          height: runner,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: runner / 2 - 4,
                child: Container(
                  height: 8,
                  decoration: BoxDecoration(
                    // Dark enough to be seen on both the white and green rows.
                    color: Colors.black.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Positioned(
                right: 0,
                top: 0,
                child: Icon(Icons.flag_rounded, size: runner - 4, color: AppColors.muted),
              ),
              Positioned.fill(
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(_race),
                  tween: Tween(begin: 0, end: frac),
                  duration: const Duration(milliseconds: 3000),
                  curve: Curves.easeOutCubic,
                  builder: (context, v, _) => Align(
                    // -1 is the start line, 1 is the finish flag.
                    alignment: Alignment(v * 2 - 1, 0),
                    child: Container(
                      width: runner,
                      height: runner,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      // The member's first letter, so every runner is known.
                      child: Text(
                        initial,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _GiftDialog extends StatefulWidget {
  const _GiftDialog({required this.name, required this.max});
  final String name;
  final int max;

  @override
  State<_GiftDialog> createState() => _GiftDialogState();
}

class _GiftDialogState extends State<_GiftDialog> {
  int _n = 1;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Gift coins to ${widget.name}'),
      content: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            onPressed: _n > 1 ? () => setState(() => _n--) : null,
            icon: const Icon(Icons.remove_circle_outline_rounded),
          ),
          Text(
            '$_n',
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
          ),
          IconButton(
            onPressed: _n < widget.max ? () => setState(() => _n++) : null,
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.greenDark),
          onPressed: () => Navigator.pop(context, _n),
          child: const Text('Send'),
        ),
      ],
    );
  }
}
