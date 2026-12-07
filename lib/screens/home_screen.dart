import '../services/language_service.dart';

import 'dart:async';

import 'package:flutter/material.dart' hide Text;

import '../widgets/app_text.dart';

import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../config/hero_images.dart';
import '../data/live_schedule.dart';
import '../data/mock_data.dart';
import '../services/profile_service.dart';
import '../services/remote_data.dart';
import '../services/rewards_service.dart';
import '../services/youtube_shorts_service.dart';
import '../theme/app_theme.dart';
import '../widgets/design.dart';
import '../widgets/hero_slider.dart';
import '../widgets/notification_bell.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/program_card.dart';
import '../widgets/program_image.dart';
import '../widgets/short_tile.dart';
import '../widgets/ui.dart';
import 'article_detail_screen.dart';
import 'articles_screen.dart';
import 'free_sessions_screen.dart';
import 'live_sessions_screen.dart';
import 'meditation_sound_screen.dart';
import 'all_shorts_screen.dart';
import 'program_detail_screen.dart';
import 'programs_screen.dart';
import 'progress_screen.dart';
import 'search_index.dart';
import 'short_player_screen.dart';
import 'session_countdown_screen.dart';

/// Raised when the Home button of the bottom bar is tapped, so Home goes back
/// to the full page (no category chosen, search cleared).
final homeReset = ValueNotifier<int>(0);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onTab, this.onMenu});

  /// Switches the bottom navigation tab
  /// (0 Home, 1 Calendar, 2 Programs, 3 Community, 4 Profile).
  final ValueChanged<int> onTab;

  /// Opens the side menu (it lives in the main shell, over the bottom bar).
  final VoidCallback? onMenu;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  Timer? _attendTimer;
  Timer? _dataTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    homeReset.addListener(_showFullHome);
    _searchFocus.addListener(() {
      if (mounted) setState(() {});
    });
    youtubeShorts.load();
    // New sessions added on the server show up without reopening the app.
    _dataTimer = Timer.periodic(
      const Duration(minutes: 2),
      (_) => appData.refresh(),
    );
    _checkAttendance();
    _attendTimer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => _checkAttendance(),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    _checkAttendance();
    // Back on screen: show sessions added meanwhile without waiting.
    appData.refresh();
  }

  /// Adds the class attendance coins by itself once the member has stayed in
  /// the class long enough.
  void _checkAttendance() {
    final earned = appRewards.checkClassAttendance();
    if (earned > 0 && mounted) {
      showCoinSnack(context, 'Class attended', earned);
    }
    final program = appRewards.checkProgramCompletion(
      (title) => programs
          .firstWhere((p) => p.title == title, orElse: () => programs.first)
          .weeks,
    );
    if (program > 0 && mounted) {
      showCoinSnack(context, 'Program completed', program);
    }
  }

  final _search = TextEditingController();
  final _scroll = ScrollController();
  final _searchFocus = FocusNode();
  final _liveController = PageController();
  final _liveIndex = ValueNotifier<int>(0);

  void _showFullHome() {
    if (!mounted) return;
    _search.clear();
    _searchFocus.unfocus();
    setState(() {
      _chip = 'All';
      _type = 'All';
    });
  }

  @override
  void dispose() {
    homeReset.removeListener(_showFullHome);
    WidgetsBinding.instance.removeObserver(this);
    _attendTimer?.cancel();
    _dataTimer?.cancel();
    _search.dispose();
    _scroll.dispose();
    _searchFocus.dispose();
    _liveController.dispose();
    _liveIndex.dispose();
    super.dispose();
  }

  // Home page palette: white page, light cards, logo green accents.
  static const _cream = AppColors.cream;
  static const _creamCard = AppColors.card;
  static const _goldLine = AppColors.border;

  void _push(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  /// Opens [screen] and awards the coins for [task] once per day.
  void _pushFor(String task, Widget screen) {
    final earned = appRewards.complete(task);
    showCoinSnack(
      context,
      rewardTasks.firstWhere((t) => t.id == task).label.replaceAll('\n', ' '),
      earned,
    );
    _push(screen);
  }

  /// Next 5:00 AM session, today or tomorrow.
  DateTime _nextLiveStart() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 5);
    // While today's class is still on (5:00 - 6:00 AM) it is the current one.
    final end = today.add(const Duration(hours: 1));
    if (AppRewards.isClassDay(today) && now.isBefore(end)) return today;
    // Next class day (no class on Sunday).
    var next = today.add(const Duration(days: 1));
    while (!AppRewards.isClassDay(next)) {
      next = next.add(const Duration(days: 1));
    }
    return next;
  }

  void _joinLive() => _push(
    SessionCountdownScreen(
      title: 'Relax & Reconnect',
      startsAt: _nextLiveStart(),
      awardsAttendance: true,
    ),
  );

  /// Everything that matches what was typed, best matches first.
  List<SearchEntry> get _matches {
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final index = buildSearchIndex(
      open: _push,
      onTab: widget.onTab,
      openFor: _pushFor,
    );
    final scored = [
      for (final e in index)
        if (e.score(q) > 0 && (_type == 'All' || e.type == _type))
          (e, e.score(q)),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    return [for (final s in scored) s.$1];
  }

  /// What the search looks through: everything, or one kind of result.
  var _type = 'All';
  static const _types = [
    ('All', LucideIcons.layoutGrid),
    ('Program', LucideIcons.bookOpen),
    ('Live Session', LucideIcons.video),
    ('Article', LucideIcons.newspaper),
    ('Short', LucideIcons.circlePlay),
    ('Page', LucideIcons.layoutTemplate),
  ];

  static String _typeLabel(String type) => switch (type) {
    'All' => 'Everything',
    'Program' => 'Programs',
    'Live Session' => 'Live sessions',
    'Article' => 'Articles',
    'Short' => 'Shorts',
    _ => 'App pages',
  };

  /// The search box in the green header.
  Widget _searchBox() {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: AppColors.softShadow,
      ),
      child: TextField(
        controller: _search,
        focusNode: _searchFocus,
        textInputAction: TextInputAction.search,
        onChanged: (_) => setState(() {}),
        onSubmitted: (v) => setState(() => _remember(v)),
        style: const TextStyle(fontSize: 15),
        cursorColor: AppColors.green,
        textAlignVertical: TextAlignVertical.center,
        decoration: InputDecoration(
          hintText: tr('Search classes, programs, articles...'),
          hintStyle: const TextStyle(fontSize: 14, color: AppColors.muted),
          filled: true,
          fillColor: Colors.white,
          isDense: true,
          prefixIcon: const Icon(LucideIcons.search, color: AppColors.muted),
          suffixIcon: _search.text.isEmpty
              ? null
              : IconButton(
                  iconSize: 18,
                  icon: const Icon(LucideIcons.x),
                  onPressed: () => setState(_search.clear),
                ),
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(28),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(28),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(28),
            borderSide: const BorderSide(color: AppColors.green, width: 1.6),
          ),
        ),
      ),
    );
  }

  /// Lets the member narrow the search to one kind of result.
  void _openFilter() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Search in',
              style: TextStyle(
                fontFamily: AppFonts.heading,
                fontSize: 20,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Choose what you want to find.',
              style: TextStyle(color: AppColors.muted, fontSize: 14),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (name, icon) in _types)
                  ChoiceChip(
                    avatar: Icon(
                      icon,
                      size: 18,
                      color: _type == name ? Colors.white : AppColors.green,
                    ),
                    label: Text(_typeLabel(name)),
                    selected: _type == name,
                    showCheckmark: false,
                    labelStyle: TextStyle(
                      color: _type == name ? Colors.white : AppColors.text,
                    ),
                    onSelected: (_) {
                      setState(() => _type = name);
                      Navigator.pop(context);
                      _searchFocus.requestFocus();
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Which part of Home is shown: everything, or one kind of content.
  var _chip = 'All';
  static const _chips = ['Live', 'Programs', 'Articles', 'Shorts', 'Community'];

  /// True once the page has been scrolled up past the photo banner.
  var _scrolled = false;

  /// The top row: profile picture (opens the menu), app name and the bell.
  /// [white] is kept for when the row sits on the photo.
  Widget _headerRow({required bool white}) {
    Widget square(Widget child) => Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: AppColors.softShadow,
      ),
      child: IconButtonTheme(
        data: IconButtonThemeData(
          style: IconButton.styleFrom(foregroundColor: AppColors.greenDark),
        ),
        child: IconTheme(
          data: const IconThemeData(color: AppColors.greenDark),
          child: child,
        ),
      ),
    );
    return Row(
      children: [
        // Profile picture opens the menu.
        GestureDetector(
          onTap: () => widget.onMenu?.call(),
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: AppColors.softShadow,
            ),
            child: const ProfileAvatar(radius: 22),
          ),
        ),
        const Spacer(),
        square(const NotificationBell()),
      ],
    );
  }

  /// The top of the page: the photo banner with the profile picture and the
  /// bell on it. Everything here scrolls away with the page, nothing stays
  /// fixed at the top.
  Widget _headerSliver() {
    final inset = MediaQuery.paddingOf(context).top;
    final onPhoto = _search.text.trim().isEmpty && !_searchFocus.hasFocus;
    final row = Padding(
      padding: EdgeInsets.fromLTRB(20, inset + 14, 20, 0),
      child: _headerRow(white: onPhoto),
    );
    return SliverToBoxAdapter(
      child: onPhoto
          ? Column(
              children: [
                _bannerTopRow(inset),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _banner(),
                ),
              ],
            )
          : row,
    );
  }

  /// The search bar, drawn above the scrolling page. It starts right under the
  /// banner, moves up with the page, and stops just under the status bar, so
  /// it stays fixed there while the rest scrolls.
  Widget _pinnedSearch() {
    final inset = MediaQuery.paddingOf(context).top;
    final onPhoto = _search.text.trim().isEmpty && !_searchFocus.hasFocus;
    // Where the bar sits before any scrolling: under the banner, or under the
    // plain top row while searching.
    // The header row (72) and the banner card (330) come first.
    final startTop = onPhoto ? inset + 72 + 330 + 14 : inset + 62 + 4;
    final stopTop = inset + 8;
    return AnimatedBuilder(
      animation: _scroll,
      builder: (context, _) {
        final offset = _scroll.hasClients ? _scroll.offset : 0.0;
        final raw = startTop - offset;
        final pinned = raw <= stopTop;
        return Stack(
          children: [
            // A plain strip behind the bar once it is fixed, so the page does
            // not show through between the bar and the status bar.
            if (pinned)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: stopTop + 54 + 8,
                child: const ColoredBox(color: AppColors.cream),
              ),
            Positioned(
              top: pinned ? stopTop : raw,
              left: 20,
              right: 20,
              height: 54,
              child: _searchRow(),
            ),
          ],
        );
      },
    );
  }

  /// The search box and the filter button, inside the green header.
  Widget _searchRow() {
    return Row(
      children: [
        Expanded(child: SizedBox(height: 54, child: _searchBox())),
        const SizedBox(width: 12),
        InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: _openFilter,
          child: Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: _type == 'All' ? Colors.white : AppColors.green,
              shape: BoxShape.circle,
              boxShadow: AppColors.softShadow,
            ),
            child: Icon(
              LucideIcons.slidersHorizontal,
              color: _type == 'All' ? AppColors.text : Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  static const _categoryIcons = {
    'All': LucideIcons.layoutGrid,
    'Live': LucideIcons.video,
    'Programs': LucideIcons.bookOpen,
    'Articles': LucideIcons.newspaper,
    'Shorts': LucideIcons.circlePlay,
    'Community': LucideIcons.users,
  };

  /// The content groups as simple text pills in a row that slides sideways.
  /// The chosen one is filled amber. No icons.
  Widget _categoryRow() {
    return SizedBox(
      height: 60,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
        children: [
          for (final name in const ['All', ..._chips])
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (name == 'Community') {
                    widget.onTab(3);
                    return;
                  }
                  setState(
                    () => _chip = name == 'All' || _chip == name ? 'All' : name,
                  );
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    color: _chip == name ? AppColors.greenDark : Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: AppColors.softShadow,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _categoryIcons[name]!,
                        size: 20,
                        color: _chip == name ? Colors.white : AppColors.green,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        tr(name),
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: _chip == name
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: _chip == name ? Colors.white : AppColors.text,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Words the member searched for, newest first.
  final _recent = <String>[];

  void _remember(String word) {
    final w = word.trim();
    if (w.isEmpty) return;
    _recent
      ..removeWhere((r) => r.toLowerCase() == w.toLowerCase())
      ..insert(0, w);
    if (_recent.length > 6) _recent.removeLast();
  }

  /// Shown while the search box is selected and still empty: the recent
  /// searches, then quick tiles to the main places.
  List<Widget> _searchStart() {
    final tiles = _quickItems.take(4).toList();
    return [
      if (_recent.isNotEmpty) ...[
        const SectionHeader('Recent searches'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final r in _recent)
              ActionChip(
                avatar: const Icon(LucideIcons.search, size: 16),
                label: Text(r),
                backgroundColor: Colors.white,
                side: const BorderSide(color: AppColors.border),
                shape: const StadiumBorder(),
                onPressed: () => setState(() {
                  _search.text = r;
                  _search.selection = TextSelection.collapsed(offset: r.length);
                }),
              ),
          ],
        ),
        const SizedBox(height: 26),
      ],
      const SectionHeader('Quick finds'),
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.7,
        children: [
          for (final t in tiles)
            RoundCard(
              padding: const EdgeInsets.all(12),
              onTap: () {
                _searchFocus.unfocus();
                t.$3();
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: AppColors.mint,
                        child: Icon(t.$1, size: 18, color: AppColors.greenDark),
                      ),
                      const Spacer(),
                      const Icon(
                        LucideIcons.arrowUpRight,
                        size: 16,
                        color: AppColors.greenDark,
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    t.$2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.text,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ];
  }

  /// The sections for the chip that is selected.
  List<Widget> _sections() {
    Widget gap() => const SizedBox(height: 30);
    final live = [
      _fancyHeader(
        'LIVE CLASSES',
        'Upcoming Live Session',
        () => _push(const LiveSessionsScreen()),
      ),
      const SizedBox(height: 12),
      _liveCard(),
    ];
    final arts = [
      _header('Latest Articles', () => _push(const ArticlesScreen())),
      _latestArticles(),
    ];
    final shortsRow = [
      _header(
        'Shorts for You',
        () => _push(
          // The channel's Shorts when connected, otherwise the sample audio
          // sessions.
          youtubeShorts.items.isEmpty
              ? const FreeSessionsScreen()
              : const AllShortsScreen(),
        ),
      ),
      _shorts(),
    ];
    return switch (_chip) {
      'Live' => [...live],
      'Programs' => [_header('Programs', null), _programs(grid: true)],
      'Articles' => [_header('Articles', null), _latestArticles(grid: true)],
      'Shorts' => [...shortsRow],
      _ => [
        _dailyPathHeader(),
        _hero(),
        gap(),
        ...live,
        gap(),
        ..._curated(),
        gap(),
        _header('Daily Practices', null),
        _shortcuts(),
        gap(),
        ...shortsRow,
        gap(),
        ...arts,
        gap(),
        _header('Wisdom', null),
        _wisdomCard(),
      ],
    };
  }

  /// "Your Daily Path": the date, the title and the coin total.
  Widget _dailyPathHeader() {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final now = DateTime.now();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${days[now.weekday - 1]}, ${now.day} ${months[now.month - 1]}'
                      .toUpperCase(),
                  style: const TextStyle(
                    fontSize: 10.5,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Your Daily Path',
                  style: TextStyle(
                    fontFamily: 'DMSerifDisplay',
                    fontSize: 26,
                    height: 1.15,
                    color: AppColors.greenDark,
                  ),
                ),
              ],
            ),
          ),
          // Coin total: tap to see how coins are earned.
          InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: _showHowToEarn,
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.mint,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.coins,
                    color: AppColors.green,
                    size: 20,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${appRewards.coins} coins',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.greenDark,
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

  /// Matching items, shown on the home page right under the top bar.
  List<Widget> _searchResults() {
    final found = _matches;
    final head = Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${found.length} result${found.length == 1 ? '' : 's'} in '
              '${_typeLabel(_type).toLowerCase()}',
              style: const TextStyle(fontSize: 14, color: AppColors.muted),
            ),
          ),
          if (_type != 'All')
            TextButton(
              onPressed: () => setState(() => _type = 'All'),
              child: const Text('Search everything'),
            ),
        ],
      ),
    );
    if (found.isEmpty) {
      return [
        head,
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 40),
          child: Center(
            child: Text(
              'Nothing found. Try another word or filter.',
              style: TextStyle(fontSize: 16, color: AppColors.muted),
            ),
          ),
        ),
      ];
    }
    return [
      head,
      for (final e in found) ...[
        RoundCard(
          onTap: () {
            FocusScope.of(context).unfocus();
            e.onOpen();
          },
          child: Row(
            children: [
              IconBadge(icon: e.icon, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      e.subtitle.isEmpty
                          ? e.type
                          : '\${e.type}  •  \${e.subtitle}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              const Icon(LucideIcons.chevronRight, color: AppColors.greenDark),
            ],
          ),
        ),
        const SizedBox(height: 10),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    // Home page palette: logo green on a soft cream page with gold accents.
    final base = Theme.of(context);
    return Theme(
      data: base.copyWith(
        scaffoldBackgroundColor: _cream,
        cardColor: _creamCard,
        dividerColor: _goldLine,
        appBarTheme: base.appBarTheme.copyWith(backgroundColor: _cream),
        // Pill shaped buttons on Home only.
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.greenDark,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(26),
            ),
          ),
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark,
          child: ListenableBuilder(
            listenable: Listenable.merge([appRewards, appProfile, appData]),
            builder: (context, _) => Stack(
              fit: StackFit.expand,
              children: [
                NotificationListener<ScrollNotification>(
                  onNotification: (n) {
                    if (n.depth != 0 || n.metrics.axis != Axis.vertical) {
                      return false;
                    }
                    final scrolled = n.metrics.pixels > 230;
                    if (scrolled != _scrolled) {
                      setState(() => _scrolled = scrolled);
                    }
                    return false;
                  },
                  child: CustomScrollView(
                    controller: _scroll,
                    // A soft, gliding scroll: a flick slows down gently instead of flying.
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    // Everything scrolls together, nothing stays fixed at the top.
                    slivers: [
                      _headerSliver(),
                      // Empty room for the floating search bar (it is drawn above).
                      const SliverToBoxAdapter(child: SizedBox(height: 62)),
                      SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_search.text.trim().isEmpty &&
                                !_searchFocus.hasFocus)
                              _categoryRow(),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                20,
                                16,
                                20,
                                130,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: _search.text.trim().isNotEmpty
                                    ? _searchResults()
                                    : _searchFocus.hasFocus
                                    ? _searchStart()
                                    : _animated(_sections()),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // The search bar floats above the page: it follows the banner up,
                // then stays fixed under the status bar.
                _pinnedSearch(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Wraps each section so it fades in one after the other.
  List<Widget> _animated(List<Widget> items) {
    var i = 0;
    return [
      for (final w in items)
        w is SizedBox ? w : FadeSlideIn(index: i++, child: w),
    ];
  }

  /// A section title in the same serif font as "Your Daily Path", with a
  /// "See all" link when there is a page to go to.
  Widget _header(String title, VoidCallback? onSeeAll) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Text(
            tr(title),
            style: const TextStyle(
              fontFamily: 'DMSerifDisplay',
              fontSize: 22,
              height: 1.15,
              color: AppColors.greenDark,
            ),
          ),
        ),
        if (onSeeAll != null)
          GestureDetector(
            onTap: onSeeAll,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  tr('See all'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.greenDark,
                  ),
                ),
                const Icon(
                  LucideIcons.chevronRight,
                  size: 16,
                  color: AppColors.greenDark,
                ),
              ],
            ),
          ),
      ],
    ),
  );

  // ---- Photo banner -----------------------------------------------------

  void _bannerTap(int target) {
    switch (target) {
      case -1:
        _push(const MeditationSoundScreen());
      case -2:
        _joinLive();
      case -3:
        _push(const ArticlesScreen());
      case -4:
        _push(
          youtubeShorts.items.isEmpty
              ? const FreeSessionsScreen()
              : const AllShortsScreen(),
        );
      default:
        widget.onTab(target);
    }
  }

  /// The photo banner card at the top of the page; see [_PhotoBanner].
  Widget _banner() => _PhotoBanner(onTap: _bannerTap);

  /// The top row: profile picture (opens the menu) with a small green dot,
  /// "NAMASTE" and the greeting with the name, the bell and the profile button.
  Widget _bannerTopRow(double inset) {
    final hour = DateTime.now().hour;
    final hello = hour < 12
        ? 'Good morning'
        : hour < 17
        ? 'Good afternoon'
        : 'Good evening';
    final name = appProfile.firstName.isEmpty ? 'Member' : appProfile.firstName;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, inset + 10, 20, 14),
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            GestureDetector(
              onTap: () => widget.onMenu?.call(),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  const ProfileAvatar(radius: 24),
                  Positioned(
                    right: -1,
                    bottom: -1,
                    child: Container(
                      width: 13,
                      height: 13,
                      decoration: BoxDecoration(
                        color: AppColors.greenLight,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('NAMASTE'),
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 10.5,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w700,
                      color: AppColors.muted,
                    ),
                  ),
                  Text(
                    '$hello $name',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.greenDark,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: AppColors.softShadow,
              ),
              child: IconTheme(
                data: const IconThemeData(color: AppColors.greenDark),
                child: const NotificationBell(),
              ),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: () => widget.onTab(4),
              child: Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                  color: AppColors.greenDark,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  LucideIcons.user,
                  size: 22,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- Curated series -----------------------------------------------------

  /// A section title with a small line above it, the title in the serif
  /// font and a "See all" link, as in "Curated Series for You".
  Widget _fancyHeader(String? kicker, String title, VoidCallback onSeeAll) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (kicker != null) ...[
                Text(
                  tr(kicker),
                  style: const TextStyle(
                    fontSize: 10.5,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 2),
              ],
              Text(
                tr(title),
                style: const TextStyle(
                  fontFamily: 'DMSerifDisplay',
                  fontSize: 22,
                  height: 1.15,
                  color: AppColors.greenDark,
                ),
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: onSeeAll,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tr('See all'),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.greenDark,
                ),
              ),
              const Icon(
                LucideIcons.chevronRight,
                size: 16,
                color: AppColors.greenDark,
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// "Curated Series for You": the programs as big cards, in a row that
  /// slides sideways.
  List<Widget> _curated() {
    return [
      _fancyHeader(
        null,
        'Popular Programs',
        () => _push(const ProgramsScreen()),
      ),
      const SizedBox(height: 12),
      _seriesRow(),
    ];
  }

  /// The series cards side by side, sliding sideways. The height follows the
  /// phone's text size, so the text always fits.
  Widget _seriesRow() {
    final scale = MediaQuery.textScalerOf(context).scale(1.0);
    final screen = MediaQuery.sizeOf(context).width - 64;
    final cardWidth = screen < 240 ? 240.0 : screen;
    return SizedBox(
      // 208 for the picture, bars and gaps; 80 for the three text lines;
      // 28 so the soft shadow under the cards is not cut.
      height: 208 + 80 * scale + 28,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 28),
        itemCount: programs.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (_, i) => SizedBox(
          width: cardWidth,
          child: ProgramSeriesCard(
            program: programs[i],
            index: i,
            onTap: () => _push(ProgramDetailScreen(program: programs[i])),
          ),
        ),
      ),
    );
  }

  // ---- Hero -------------------------------------------------------------

  /// "Weekly Routine": a minimal card. Left: the big value (classes done of
  /// the goal), a short line and the join button. Right: one painting. Below:
  /// a clear row of the six class days.
  Widget _hero() {
    final goal = AppRewards.weeklyGoal;
    final week = appRewards.weekAttendance();
    final done = week.where((d) => d).length;
    final left = (goal - done).clamp(0, goal);
    final streak = appRewards.currentStreak;
    const dayNames = ['M', 'T', 'W', 'T', 'F', 'S'];
    final todayIndex = DateTime.now().weekday - 1;
    final line = left == 0
        ? 'Weekly goal reached'
        : '$left more ${left == 1 ? "class" : "classes"} to your goal';
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        // Soft green at the top, fading lighter towards the day row.
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFD3ECD9), Color(0xFFDDF0E1)],
        ),
        borderRadius: BorderRadius.circular(30),
        // A thin edge, so the card shows clearly on the page without a shadow.
        border: Border.all(color: const Color(0xFFC4E0CB)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'WEEKLY ROUTINE',
                        style: TextStyle(
                          fontSize: 11,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w800,
                          color: AppColors.green,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.mint,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            LucideIcons.flame,
                            size: 14,
                            color: AppColors.green,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$streak day streak',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.greenDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 136,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 9,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  '$done',
                                  style: const TextStyle(
                                    fontFamily: AppFonts.heading,
                                    fontSize: 44,
                                    height: 1,
                                    color: AppColors.greenDark,
                                  ),
                                ),
                                Text(
                                  ' / $goal',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              line,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.3,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        flex: 11,
                        // Only the picture: no white panel, and the picture has no
                        // white background. It fills the space (cover), top first.
                        // Change the two factors to make it smaller or bigger.
                        // A round picture: a circle as big as the space allows.
                        child: LayoutBuilder(
                          builder: (context, box) {
                            final d = box.maxWidth < box.maxHeight
                                ? box.maxWidth
                                : box.maxHeight;
                            return Center(
                              child: SizedBox(
                                width: d,
                                height: d,
                                // The drawings have no background, so a soft
                                // white disc shows the round shape.
                                child: ClipOval(
                                  child: ColoredBox(
                                    color: Colors.white.withValues(alpha: 0.75),
                                    child: const _RotatingPose(cover: true),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                _routineStats(),
              ],
            ),
          ),
          // The six class days on a lighter band: white circle = not yet,
          // green tick = attended, dark filled with a ring = today. A small
          // dot sits under each day.
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            color: Colors.white.withValues(alpha: 0.4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = 0; i < week.length; i++)
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: i == todayIndex
                            ? const EdgeInsets.all(3)
                            : EdgeInsets.zero,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: i == todayIndex
                              ? Border.all(color: AppColors.greenDark, width: 2)
                              : null,
                        ),
                        child: Container(
                          width: i == todayIndex ? 34 : 40,
                          height: i == todayIndex ? 34 : 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i == todayIndex
                                ? AppColors.greenDark
                                : week[i]
                                ? AppColors.green
                                : Colors.white,
                          ),
                          child: week[i] && i != todayIndex
                              ? const Icon(
                                  LucideIcons.check,
                                  size: 18,
                                  color: Colors.white,
                                )
                              : Text(
                                  dayNames[i],
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: i == todayIndex
                                        ? Colors.white
                                        : AppColors.greenDark,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---- Shortcuts --------------------------------------------------------

  /// Every place in the app, one tap away.
  List<(IconData, String, VoidCallback)> get _quickItems => [
    (LucideIcons.video, 'Live', _joinLive),
    (
      LucideIcons.brain,
      'Meditation',
      () => _push(const MeditationSoundScreen()),
    ),
    (LucideIcons.video, 'Live Class', _joinLive),
    (LucideIcons.bookOpen, 'Programs', () => _push(const ProgramsScreen())),
    (LucideIcons.calendarDays, 'Calendar', () => widget.onTab(1)),
    (LucideIcons.newspaper, 'Articles', () => _push(const ArticlesScreen())),
    (
      LucideIcons.circlePlay,
      'Shorts',
      () => _push(
        youtubeShorts.items.isEmpty
            ? const FreeSessionsScreen()
            : const AllShortsScreen(),
      ),
    ),
    (LucideIcons.users, 'Community', () => widget.onTab(3)),
  ];

  Widget _shortcuts() {
    // Soft text tiles (like "Daily Practices" in the reference design): a
    // name and a short line, no icon boxes.
    final items = [
      for (final i in _quickItems)
        if (!_chips.contains(i.$2)) i,
    ];
    const subs = {
      'Meditation': 'Calm your mind',
      'Live Class': 'Join live class',
      'Calendar': 'Days and events',
    };
    const gap = 10.0;
    return LayoutBuilder(
      builder: (context, box) {
        final count = items.isEmpty ? 1 : items.length.clamp(1, 3);
        final w = (box.maxWidth - gap * (count - 1)) / count;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final (n, (icon, label, onTap)) in items.indexed)
              SizedBox(
                width: w,
                child: InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: onTap,
                  child: Container(
                    height: 92,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.pastel(n),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: AppColors.softShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Icon(icon, size: 26, color: AppColors.green),
                        const Spacer(),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            maxLines: 1,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.text,
                            ),
                          ),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            subs[label] ?? '',
                            maxLines: 1,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  // ---- Coins / streak / progress ---------------------------------------

  /// "My coins": the total, what came today and this week, the latest coin
  /// entries with their dates, and what can still be earned today.
  void _showHowToEarn() {
    final week = appRewards.coinsThisWeek().fold<int>(0, (a, b) => a + b);
    final today = appRewards.coinsToday;
    final recent = appRewards.history.take(5).toList();

    Widget box(String label, String value) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.mint,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.greenDark,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        maxChildSize: 0.95,
        minChildSize: 0.4,
        builder: (context, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Row(
              children: [
                const Icon(LucideIcons.coins, color: AppColors.green, size: 34),
                const SizedBox(width: 8),
                Text(
                  '${appRewards.coins} coins',
                  style: const TextStyle(
                    fontFamily: AppFonts.heading,
                    fontSize: 28,
                    color: AppColors.text,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'This is the coins you have now.',
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                box('Today', '+$today'),
                const SizedBox(width: 10),
                box('This week', '+$week'),
                const SizedBox(width: 10),
                box(
                  'To 500',
                  '${(AppRewards.redeemCoins - appRewards.coins).clamp(0, AppRewards.redeemCoins)}',
                ),
              ],
            ),
            const SizedBox(height: 22),
            const Text(
              'Where your coins came from',
              style: TextStyle(
                fontFamily: AppFonts.heading,
                fontSize: 18,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 8),
            if (recent.isEmpty)
              const Text(
                'No coins yet. Attend the daily class to earn your first '
                'coins.',
                style: TextStyle(color: AppColors.muted),
              )
            else
              for (final e in recent)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    e.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(ProgressScreen.when(e.time)),
                  trailing: Text(
                    '${e.points >= 0 ? '+' : ''}${e.points}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: e.points >= 0
                          ? AppColors.greenDark
                          : AppColors.live,
                    ),
                  ),
                ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  _push(const ProgressScreen());
                },
                child: const Text('See full history and attendance  →'),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Earn more today',
              style: TextStyle(
                fontFamily: AppFonts.heading,
                fontSize: 18,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Each activity earns coins once a day. Attending the class on '
              'consecutive days grows your streak.',
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
            const SizedBox(height: 6),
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
                subtitle: Text(
                  appRewards.isDone(t.id) ? 'Done today' : 'Not yet',
                ),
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
      ),
    );
  }

  /// The My Progress facts, inside the Weekly Routine card: three tiles
  /// (coins, classes, programs), each with an arrow that opens its own page,
  /// and the coins toward a free paid program.
  Widget _routineStats() {
    final coins = appRewards.coins;
    final need = AppRewards.redeemCoins;
    final today = appRewards.coinsToday;

    Widget tile(
      IconData icon,
      String value,
      String label,
      VoidCallback onTap,
    ) => Expanded(
      child: Material(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 18, color: AppColors.green),
                    const Spacer(),
                    const Icon(
                      LucideIcons.arrowUpRight,
                      size: 16,
                      color: AppColors.greenDark,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 20,
                      height: 1.1,
                      fontWeight: FontWeight.w800,
                      color: AppColors.greenDark,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return Column(
      children: [
        const SizedBox(height: 12),
        Container(height: 1, color: const Color(0xFFC4E0CB)),
        const SizedBox(height: 12),
        Row(
          children: [
            // Coins: the total, today's coins and how to earn more.
            tile(
              LucideIcons.coins,
              '$coins',
              today > 0 ? 'Coins  +$today' : 'Coins',
              _showHowToEarn,
            ),
            const SizedBox(width: 8),
            // Classes: the attendance page.
            tile(
              LucideIcons.video,
              '${appRewards.classesAttended}',
              'Classes',
              () => _push(const ProgressScreen()),
            ),
            const SizedBox(width: 8),
            // Programs: all the programs, the registered ones marked.
            tile(
              LucideIcons.bookOpen,
              '${appRewards.registered.length}',
              'Programs',
              () => _push(const ProgramsScreen()),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Coins to join a paid program free',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ),
            Text(
              '$coins / $need',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.greenDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: (coins / need).clamp(0.0, 1.0),
            minHeight: 7,
            backgroundColor: Colors.white.withValues(alpha: 0.75),
            color: AppColors.green,
          ),
        ),
      ],
    );
  }

  // ---- Earn points ------------------------------------------------------

  // ---- Shorts -----------------------------------------------------------

  Widget _shorts() {
    return ListenableBuilder(
      listenable: youtubeShorts,
      builder: (context, _) {
        final yt = youtubeShorts.items;
        final count = yt.isNotEmpty ? yt.length : shorts.length;
        return SizedBox(
          height: _shortHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: count,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              if (yt.isNotEmpty) {
                final s = yt[i];
                return _shortTile(
                  title: s.title,
                  image: s.thumbnail,
                  onTap: () => _push(ShortPlayerScreen(short: s)),
                );
              }
              final s = shorts[i];
              return _shortTile(
                title: s.title,
                colors: s.colors,
                badge: s.duration,
                onTap: () => _push(const FreeSessionsScreen()),
              );
            },
          ),
        );
      },
    );
  }

  /// Size of one Short in the Home row: a tall card, like a video.
  static const _shortWidth = 190.0;
  static const _shortHeight = 305.0;

  /// One Short in the Home row: every tile has the same width.
  Widget _shortTile({
    required String title,
    required VoidCallback onTap,
    String? image,
    List<Color>? colors,
    String? badge,
  }) => SizedBox(
    width: _shortWidth,
    child: ShortTile(
      title: title,
      onTap: onTap,
      image: image,
      colors: colors,
      badge: badge,
    ),
  );

  // ---- Live session -----------------------------------------------------

  Widget _liveCard() {
    // One card for each daily session (morning and evening); swipe sideways.
    // Same look as the "Curated Series" cards: a photo with labels, the title
    // with the date, the time, and the join button.
    final items = upcomingSlots();
    final scale = MediaQuery.textScalerOf(context).scale(1.0);
    Widget pill(String text, Color background, Color color, {IconData? icon}) =>
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 13, color: color),
                const SizedBox(width: 4),
              ],
              Text(
                text,
                style: TextStyle(
                  fontSize: 11.5,
                  letterSpacing: 0.6,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
        );
    return SizedBox(
      // Room for the picture, the text and the button, and the soft shadow.
      height: 206 + 60 * scale,
      child: Stack(
        children: [
          // One full width card at a time; swipe sideways for the next
          // session. Nothing of the next card shows at the side.
          PageView.builder(
            controller: _liveController,
            onPageChanged: (i) => _liveIndex.value = i,
            itemCount: items.length,
            itemBuilder: (_, i) {
              final (slot, start) = items[i];
              final live = slot.isLive(start);
              return Padding(
                padding: const EdgeInsets.only(bottom: 28),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: AppColors.softShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: SizedBox(
                          height: 96,
                          width: double.infinity,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.asset(
                                i.isEven
                                    ? 'assets/images/login_bg.webp'
                                    : heroImages.first,
                                fit: BoxFit.cover,
                                alignment: Alignment(0, i.isEven ? 0.35 : -0.2),
                                cacheWidth: 900,
                                errorBuilder: (_, _, _) => const ColoredBox(
                                  color: AppColors.greenLight,
                                ),
                              ),
                              Positioned(
                                left: 10,
                                top: 10,
                                child: Row(
                                  children: [
                                    pill(
                                      'FREE',
                                      AppColors.greenDark,
                                      Colors.white,
                                    ),
                                    if (live) ...[
                                      const SizedBox(width: 6),
                                      pill(
                                        'LIVE NOW',
                                        AppColors.live,
                                        Colors.white,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              Positioned(
                                right: 10,
                                bottom: 10,
                                child: pill(
                                  slot.timeRange(start),
                                  Colors.white,
                                  AppColors.greenDark,
                                  icon: LucideIcons.clock,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        slot.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.greenDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${LiveSlot.dayText(start)}  ·  ${slot.repeatText}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: AppColors.muted,
                        ),
                      ),
                      const Spacer(),
                      FilledButton.icon(
                        onPressed: () => _push(
                          SessionCountdownScreen(
                            title: slot.title,
                            startsAt: start,
                            awardsAttendance: slot.awardsAttendance,
                            classLength: Duration(minutes: slot.minutes),
                            zoomUrl: slot.zoomUrl,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(42),
                        ),
                        icon: const Icon(LucideIcons.arrowRight, size: 16),
                        iconAlignment: IconAlignment.end,
                        label: Text(live ? 'Join Now' : 'Join Live Session'),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          if (items.length > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 6,
              child: ValueListenableBuilder<int>(
                valueListenable: _liveIndex,
                builder: (_, page, _) => Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var d = 0; d < items.length; d++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: d == page ? 18 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: d == page
                              ? AppColors.greenDark
                              : AppColors.border,
                          borderRadius: BorderRadius.circular(3),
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

  // ---- Wisdom -----------------------------------------------------------

  static const _wisdom = <(String, String)>[
    ('Peace comes from within. Do not seek it without.', 'Buddha'),
    (
      'Yoga is the journey of the self, through the self, to the self.',
      'Bhagavad Gita',
    ),
    ('Health is the greatest gift, contentment the greatest wealth.', 'Buddha'),
    ('The mind is everything. What you think, you become.', 'Buddha'),
    ('Truth is one; the wise call it by many names.', 'Rig Veda'),
  ];

  /// Wisdom quotes in soft green cards, swiped sideways. The first card
  /// changes with the day.
  Widget _wisdomCard() {
    final today = DateTime.now().difference(DateTime(2026)).inDays;
    return SizedBox(
      height: 150,
      child: PageView.builder(
        controller: PageController(
          viewportFraction: 0.93,
          initialPage: today % _wisdom.length,
        ),
        padEnds: false,
        itemCount: _wisdom.length,
        itemBuilder: (_, i) {
          final (text, by) = _wisdom[i];
          return Padding(
            padding: EdgeInsets.only(right: i == _wisdom.length - 1 ? 0 : 10),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: AppColors.heroGradient,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    LucideIcons.quote,
                    size: 22,
                    color: AppColors.green,
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: Text(
                      text,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppFonts.heading,
                        fontSize: 17,
                        height: 1.3,
                        color: AppColors.greenDark,
                      ),
                    ),
                  ),
                  Text(
                    '— $by',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ---- Programs ---------------------------------------------------------

  /// Programs as shop style cards: a row on All, a 2 column grid on its chip.
  Widget _programs({bool grid = false}) {
    Widget card(ProgramItem p, {double? width}) {
      final done = appRewards.isRegistered(p.title);
      return ItemCard(
        width: width,
        image: ProgramImage(program: p, radius: 0, iconSize: 40),
        tag: p.level,
        title: p.title,
        text: p.about.isEmpty ? '${p.weeks} week program' : p.about,
        footer: done ? 'Registered ✓' : '₹${p.price}  ·  ${p.weeks} wk',
        onTap: () => _push(ProgramDetailScreen(program: p)),
      );
    }

    if (grid) {
      return GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.66,
        children: [for (final p in programs) card(p)],
      );
    }
    return SizedBox(
      height: 250,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: programs.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final p = programs[i];
          return ProductCard(
            image: ProgramImage(program: p, radius: 0, iconSize: 40),
            badge: appRewards.isRegistered(p.title) ? 'Registered ✓' : p.level,
            title: p.title,
            subtitle: '${p.weeks} weeks',
            price: '₹${p.price}',
            onTap: () => _push(ProgramDetailScreen(program: p)),
          );
        },
      ),
    );
  }

  // ---- Articles ---------------------------------------------------------

  /// Latest articles in the same style as the Popular Programs cards: a soft
  /// green gradient card with a picture, the title and the reading time. The
  /// four pictures are used in turn.
  Widget _latestArticles({bool grid = false}) {
    Widget card(Article a, int i, {double? width}) {
      return GestureDetector(
        onTap: () => _push(ArticleDetailScreen(article: a)),
        child: Container(
          width: width,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: AppColors.heroGradient,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  a.category,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.greenDark,
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.asset(
                      a.image ?? 'assets/images/articles/art_${i % 4 + 1}.webp',
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      cacheWidth: 600,
                      errorBuilder: (_, _, _) =>
                          const ColoredBox(color: AppColors.mint),
                    ),
                  ),
                ),
              ),
              Text(
                a.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14.5,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  color: AppColors.greenDark,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(
                    LucideIcons.clock,
                    size: 14,
                    color: AppColors.muted,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${a.readMin} min read',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    if (grid) {
      return GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.7,
        children: [for (final (i, a) in articles.indexed) card(a, i)],
      );
    }
    // Every article, in a row that scrolls sideways (same size as Popular).
    return SizedBox(
      height: 262,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: articles.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, i) => card(articles[i], i, width: 190),
      ),
    );
  }
}

/// The photo banner at the top of Home. It keeps its own page number, so the
/// photos sliding by themselves only redraw the banner, not the whole page.
class _PhotoBanner extends StatefulWidget {
  const _PhotoBanner({required this.onTap});

  /// Called with where the slide's button goes.
  final ValueChanged<int> onTap;

  @override
  State<_PhotoBanner> createState() => _PhotoBannerState();
}

class _PhotoBannerState extends State<_PhotoBanner> {
  // Label, title, button, and where the button goes (0-4 is a bottom tab,
  // -1 the meditation page, -2 live, -3 articles, -4 shorts).
  // The last two are the small line above the title and the line under it.
  static const _slides = [
    (
      'DAILY PRACTICE',
      'Continue Your\nJourney',
      'Start now',
      -1,
      'MORNING CALM',
      'Sounds to settle your day',
    ),
    (
      'LIVE CLASS',
      'Join the Live\nSession',
      'Join now',
      -2,
      'MORNING RITUAL · 1 HOUR',
      'Sunrise Prana & Asanas',
    ),
    (
      'PROGRAMS',
      'Grow with Our\nPrograms',
      'Explore',
      2,
      'STRUCTURED GUIDANCE',
      'Step by step courses',
    ),
    (
      'COMMUNITY',
      'Connect with\nOur Family',
      'Join now',
      3,
      'TOGETHER',
      'Practise with our family',
    ),
    (
      'ARTICLES',
      'Read Our Latest\nArticles',
      'Read now',
      -3,
      'WISDOM',
      'Simple reads for you',
    ),
    (
      'SHORTS',
      'Watch Short\nSessions',
      'Watch now',
      -4,
      'QUICK PRACTICE',
      'Short sessions to watch',
    ),
  ];
  var _page = 0;

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_page % _slides.length];
    const height = 330.0;
    return GestureDetector(
      onTap: () => widget.onTap(slide.$4),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              HeroSlider(
                height: height,
                dotsInside: true,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  // One page for each slide; the pictures take turns.
                  for (final url in [
                    for (var i = 0; i < _slides.length; i++)
                      heroImages[i % heroImages.length],
                  ])
                    url.startsWith('http')
                        ? Image.network(
                            url,
                            cacheWidth: 1080,
                            fit: BoxFit.cover,
                            alignment: const Alignment(0, -0.3),
                            // Soft green (never black) while a photo loads, or
                            // if there is no internet.
                            loadingBuilder: (_, child, progress) =>
                                progress == null
                                ? child
                                : const ColoredBox(color: AppColors.greenLight),
                            errorBuilder: (_, _, _) =>
                                const ColoredBox(color: AppColors.greenLight),
                          )
                        : Image.asset(
                            url,
                            cacheWidth: 1080,
                            fit: BoxFit.cover,
                            alignment: const Alignment(0, -0.5),
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                ],
              ),
              // Soft dark fade at the bottom, so the white title and the
              // button are always easy to read on any picture.
              const Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0.0, 0.45, 1.0],
                        colors: [
                          Color(0x33000000),
                          Color(0x00000000),
                          Color(0xB3000000),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 22,
                right: 22,
                bottom: 34,
                child: IgnorePointer(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        slide.$5,
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 10.5,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w700,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 6),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          slide.$2,
                          textAlign: TextAlign.left,
                          style: const TextStyle(
                            fontFamily: 'DMSerifDisplay',
                            fontSize: 34,
                            height: 1.12,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        slide.$6,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              tr(slide.$3),
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.greenDark,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              LucideIcons.arrowRight,
                              size: 16,
                              color: AppColors.greenDark,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 16,
                top: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.greenDark,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    slide.$1,
                    style: const TextStyle(
                      fontSize: 10.5,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The yoga drawing in the Weekly Routine card. It changes by itself slowly, every
/// few seconds, going through all the drawings in turn. It keeps its own
/// timer, so only this small picture is redrawn, not the whole page.
class _RotatingPose extends StatefulWidget {
  const _RotatingPose({this.cover = false});

  /// Fill the whole space (cropping the painting) instead of fitting inside.
  final bool cover;

  @override
  State<_RotatingPose> createState() => _RotatingPoseState();
}

class _RotatingPoseState extends State<_RotatingPose> {
  // The Weekly Routine pictures: assets/images/yoga/weekly_1.webp ... weekly_11.webp
  static const _count = 11;
  static final _files = [for (var i = 1; i <= _count; i++) 'weekly_$i'];
  static const _every = Duration(seconds: 5);

  Timer? _timer;

  // Start on a different drawing each day.
  late var _index = DateTime.now().day % _count;

  ImageProvider _provider(int i) => ResizeImage(
    AssetImage('assets/images/yoga/${_files[i]}.webp'),
    width: 900,
  );

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(_every, (_) {
      if (mounted) setState(() => _index = (_index + 1) % _count);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Load them all once, so the change never flashes empty.
    for (var i = 0; i < _count; i++) {
      precacheImage(_provider(i), context);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: double.infinity,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 900),
        child: Image(
          key: ValueKey(_index),
          image: _provider(_index),
          // Whole picture visible (the full meditation pose, nothing cut off).
          fit: BoxFit.contain,
          alignment: Alignment.center,
          width: double.infinity,
          height: double.infinity,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
      ),
    );
  }
}
