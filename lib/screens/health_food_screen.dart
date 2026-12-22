import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/health_tips.dart';
import '../services/health_routine.dart';
import '../services/remote_data.dart';
import '../theme/app_theme.dart';
import '../widgets/app_text.dart';
import '../widgets/plain_app_bar.dart';

/// Food: what to eat at what time on a chosen day. Today's meals can be ticked.
class HealthFoodScreen extends StatefulWidget {
  const HealthFoodScreen({super.key});

  @override
  State<HealthFoodScreen> createState() => _HealthFoodScreenState();
}

class _HealthFoodScreenState extends State<HealthFoodScreen> {
  /// Today's date; the food on this page follows it.
  DateTime get _date => DateTime.now();

  /// The app's food photo that comes closest to a meal.
  HealthyFood _foodFor(String meal) {
    final text = meal.toLowerCase();
    bool has(List<String> words) => words.any(text.contains);
    final plate = has([
      'rice',
      'chapati',
      'phulka',
      'khichdi',
      'biryani',
      'pulao',
    ]);
    final name = has(['fruit bowl'])
        ? 'Seasonal fruits'
        : !plate && has(['sundal', 'sprout', 'chaat'])
        ? 'Chickpeas and sprouts'
        : !plate && has(['salad'])
        ? 'Colourful salad'
        : !plate && has(['soup'])
        ? 'Fresh vegetables'
        : 'Home cooked meals';
    return healthyFoods.firstWhere((f) => f.name == name);
  }

  /// Which meal is chosen (0 Morning, 1 Afternoon, 2 Evening, 3 Night).
  int _mealTab = 0;

  /// Which day is chosen, counted from today.
  var _day = 0;

  /// How many days can be chosen, counting from today.
  var _daysShown = 7;

  static const _meals = ['Morning', 'Afternoon', 'Evening'];
  static const _times = ['8:00 AM', '1:00 PM', '8:00 PM'];

  /// The time in which each meal can be ticked.
  static const _windows = [
    '8:00 - 9:00 AM',
    '1:00 - 3:00 PM',
    '8:00 - 9:00 PM',
  ];
  static const _mealIcons = [
    LucideIcons.sun,
    LucideIcons.utensils,
    LucideIcons.moon,
  ];

  DateTime _dayAfter(int i) => DateTime(_date.year, _date.month, _date.day + i);

  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    _followTime();
    // Slots open and close with the clock, so the page checks it every 20 s.
    _clockTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(_followTime);
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  /// Today a slot can be opened only at its own time (or once it was eaten).
  /// Other days only show the plan.
  bool _selectable(int i) =>
      _day != 0 || healthRoutine.mealOpen(i) || healthRoutine.meals.contains(i);

  /// Today: shows the slot that is open now, or else the next one to come.
  void _followTime() {
    if (_day != 0 || _selectable(_mealTab)) return;
    for (var i = 0; i < _meals.length; i++) {
      if (_selectable(i)) {
        _mealTab = i;
        return;
      }
    }
    final hour = DateTime.now().hour;
    final next = HealthRoutine.mealStartHours.indexWhere((h) => h > hour);
    _mealTab = next < 0 ? _meals.length - 1 : next;
  }

  void _pickMeal(int i) {
    if (!_selectable(i)) {
      final msg = healthRoutine.mealOver(i)
          ? 'Time is over (${_windows[i]})'
          : 'Opens at ${_times[i]}';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(msg)));
      return;
    }
    setState(() => _mealTab = i);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: plainAppBar('Food'),
      body: ListenableBuilder(
        listenable: Listenable.merge([appData, healthRoutine]),
        builder: (context, _) {
          final eaten = healthRoutine.meals.contains(_mealTab);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              _days(),
              const SizedBox(height: 14),
              _timetable(),
              const SizedBox(height: 14),
              _plate(),
              const SizedBox(height: 16),
              if (_day == 0)
                FilledButton.icon(
                  // A meal opens at its own time, so it cannot be ticked early.
                  onPressed: eaten || healthRoutine.mealOpen(_mealTab)
                      ? () => healthRoutine.toggleMeal(_mealTab)
                      : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: eaten ? AppColors.mint : AppColors.green,
                    foregroundColor: eaten
                        ? AppColors.accentDark
                        : Colors.white,
                    minimumSize: const Size.fromHeight(54),
                    shape: const StadiumBorder(),
                  ),
                  icon: Icon(
                    eaten ? LucideIcons.circleCheck : LucideIcons.utensils,
                  ),
                  label: Text(
                    eaten
                        ? 'Eaten (tap to undo)'
                        : healthRoutine.mealOpen(_mealTab)
                        ? 'I ate this'
                        : healthRoutine.mealOver(_mealTab)
                        ? 'Time is over (${_windows[_mealTab]})'
                        : 'Opens at ${_times[_mealTab]}',
                  ),
                )
              else
                Text(
                  'You can tick only the meals of today.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted),
                ),
              if (healthRoutine.meals.isNotEmpty) ...[
                const SizedBox(height: 18),
                _eatenToday(),
              ],
              const SizedBox(height: 18),
              Text(
                'These are general wellbeing tips, not medical advice. '
                'Please consult a doctor for any health condition.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: AppColors.muted),
              ),
            ],
          );
        },
      ),
    );
  }

  static String _clock(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  /// The meals ticked today, in time order, with what was eaten and the
  /// approximate calories of them all.
  Widget _eatenToday() {
    final today = mealsForDate(_dayAfter(0));
    final eaten = healthRoutine.meals.toList()..sort();
    final kcal = eaten.fold<int>(0, (sum, i) => sum + today[i].$2);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Today I ate',
                  style: TextStyle(
                    fontFamily: AppFonts.heading,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.accentDark,
                  ),
                ),
              ),
              Text(
                '$kcal kcal',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final i in eaten)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    LucideIcons.circleCheck,
                    size: 18,
                    color: AppColors.accent,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text:
                                '${healthRoutine.mealTimes[i] == null ? _times[i] : _clock(healthRoutine.mealTimes[i]!)}  ',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.accentDark,
                            ),
                          ),
                          TextSpan(text: today[i].$1),
                        ],
                      ),
                      style: const TextStyle(fontSize: 13.5, height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// A white rounded card with the app's soft shadow.
  BoxDecoration _card([Color color = Colors.white]) => BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(24),
    boxShadow: AppColors.softShadow,
  );

  /// A row of dates to slide through; the last button adds a week.
  Widget _days() {
    return SizedBox(
      height: 74,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _daysShown + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          if (i == _daysShown) {
            return _dayBox(
              selected: false,
              onTap: () => setState(() => _daysShown += 7),
              top: 'More',
              bottom: Icon(
                LucideIcons.calendarPlus,
                size: 22,
                color: AppColors.accentDark,
              ),
            );
          }
          final d = _dayAfter(i);
          final selected = i == _day;
          return _dayBox(
            selected: selected,
            onTap: () => setState(() {
              _day = i;
              _followTime();
            }),
            top: i == 0
                ? 'Today'
                : weeklyMenu[d.weekday - 1].day.substring(0, 3),
            bottom: Text(
              '${d.day}',
              style: TextStyle(
                fontSize: 22,
                height: 1.1,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.accentDark,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _dayBox({
    required bool selected,
    required VoidCallback onTap,
    required String top,
    required Widget bottom,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 60,
        decoration: BoxDecoration(
          color: selected ? AppColors.green : AppColors.card,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: selected ? AppColors.accent : AppColors.border,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              top,
              style: TextStyle(
                fontSize: 11.5,
                color: selected ? Colors.white70 : AppColors.muted,
              ),
            ),
            const SizedBox(height: 4),
            bottom,
          ],
        ),
      ),
    );
  }

  /// The chosen day's timetable, side by side: what to eat at what time. A
  /// tap shows that meal in the big picture below.
  Widget _timetable() {
    final meals = mealsForDate(_dayAfter(_day));
    // The three cards are as tall as the one with the longest food.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [for (var i = 0; i < _meals.length; i++) _mealCard(i, meals)],
      ),
    );
  }

  Widget _mealCard(int i, List<MonthMeal> meals) {
    return Expanded(
      child: GestureDetector(
        onTap: () => _pickMeal(i),
        child: Opacity(
          opacity: _selectable(i) ? 1 : 0.5,
          child: Container(
            margin: EdgeInsets.only(left: i > 0 ? 8 : 0),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
            decoration: BoxDecoration(
              color: _mealTab == i ? AppColors.mint : AppColors.card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: _mealTab == i ? AppColors.accent : AppColors.border,
              ),
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.greenDark,
                  child: Icon(_mealIcons[i], size: 19, color: Colors.white),
                ),
                const SizedBox(height: 8),
                Text(
                  _times[i],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.accent,
                  ),
                ),
                Text(
                  _meals[i],
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: AppColors.muted),
                ),
                const SizedBox(height: 8),
                if (_day == 0 && healthRoutine.meals.contains(i))
                  Icon(
                    LucideIcons.circleCheck,
                    size: 18,
                    color: AppColors.accent,
                  )
                else if (!_selectable(i))
                  Icon(LucideIcons.lock, size: 16, color: AppColors.muted),
                Text(
                  meals[i].$1,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    color: AppColors.text,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// What to eat for the chosen day and meal: a food photo as a banner with the
  /// meal written on it, then its approximate nutrition.
  Widget _plate() {
    if (!_selectable(_mealTab)) {
      final over = healthRoutine.mealOver(_mealTab);
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 44),
        decoration: _card(),
        child: Column(
          children: [
            Icon(LucideIcons.lock, size: 34, color: AppColors.muted),
            const SizedBox(height: 12),
            Text(
              over
                  ? '${_meals[_mealTab]} time is over'
                  : '${_meals[_mealTab]} opens at ${_times[_mealTab]}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.accentDark,
              ),
            ),
            Text(
              'Open time: ${_windows[_mealTab]}',
              style: TextStyle(color: AppColors.muted),
            ),
          ],
        ),
      );
    }
    final meal = mealsForDate(_dayAfter(_day))[_mealTab];
    return Container(
      decoration: _card(),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          SizedBox(
            height: 230,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // The green stays when there is no internet for the photo.
                ColoredBox(color: AppColors.green),
                Image.network(
                  _foodFor(meal.$1).image,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        AppColors.greenDark.withValues(alpha: 0.94),
                      ],
                      stops: const [0.25, 1],
                    ),
                  ),
                ),
                Positioned(
                  left: 14,
                  top: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${_meals[_mealTab]} · ${_windows[_mealTab]}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.accentDark,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 14,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'You can eat',
                        style: TextStyle(fontSize: 12, color: Colors.white70),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        meal.$1,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: AppFonts.heading,
                          fontSize: 18,
                          height: 1.35,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                _value('${meal.$2}', 'Energy kcal'),
                _value('${meal.$3} g', 'Protein'),
                _value('${meal.$4} g', 'Carbs'),
                _value('${meal.$5} g', 'Fibre'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _value(String number, String label) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(
              number,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.accentDark,
              ),
            ),
            Text(label, style: TextStyle(fontSize: 11, color: AppColors.muted)),
          ],
        ),
      ),
    );
  }
}
