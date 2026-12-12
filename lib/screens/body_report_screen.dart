import 'package:flutter/material.dart' hide Text;
import 'package:shared_preferences/shared_preferences.dart';

import '../services/language_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_text.dart';
import '../widgets/plain_app_bar.dart';
import '../widgets/ui.dart';
import 'body_details_screen.dart';
import 'health_water_screen.dart';

/// BMI of an adult, by the usual WHO ranges.
String bmiCategory(double bmi) => bmi < 18.5
    ? 'Underweight'
    : bmi < 25
    ? 'Normal'
    : bmi < 30
    ? 'Overweight'
    : 'Obese';

double bmiOf(double kg, double cm) => kg / ((cm / 100) * (cm / 100));

/// What the details of the form say: BMI, healthy weight, water, a weight goal
/// and the history. The button at the bottom goes on to the milestones.
class BodyReportScreen extends StatefulWidget {
  const BodyReportScreen({super.key, required this.onJourney});

  final VoidCallback onJourney;

  @override
  State<BodyReportScreen> createState() => _BodyReportScreenState();
}

class _BodyReportScreenState extends State<BodyReportScreen> {
  static const _goalKey = 'bodyGoal';
  static const _goals = {
    'Gain': 'Eat a little more at each meal, with milk, nuts and pulses.',
    'Loss': 'Eat more vegetables, less sugar and oil, and walk every day.',
    'Maintain': 'Keep your meals regular and stay active every day.',
  };

  BodyDetails? _details;
  List<BodyEntry> _history = const [];
  String? _goal;
  var _period = 'Daily';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final details = await BodyDetails.load();
    final history = await BodyEntry.load();
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _details = details;
      _history = history;
      _goal = p.getString(_goalKey);
    });
  }

  Future<void> _edit() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<bool>(builder: (_) => const BodyDetailsScreen()));
    await _load();
  }

  Future<void> _setGoal(String goal) async {
    setState(() => _goal = goal);
    final p = await SharedPreferences.getInstance();
    await p.setString(_goalKey, goal);
  }

  @override
  Widget build(BuildContext context) {
    final d = _details;
    return Scaffold(
      appBar: plainAppBar(
        'Your health details',
        actions: [
          IconButton(
            tooltip: tr('Edit'),
            icon: const Icon(Icons.edit_note_rounded),
            onPressed: _edit,
          ),
        ],
      ),
      body: d == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: _cards(d),
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.greenDark,
              foregroundColor: Colors.white,
            ),
            onPressed: widget.onJourney,
            icon: const Icon(Icons.star_rounded, color: Color(0xFFFFD257)),
            label: const Text('Milestones'),
          ),
        ),
      ),
    );
  }

  List<Widget> _cards(BodyDetails d) {
    final bmi = bmiOf(d.weight, d.height);
    final adult = d.age >= 18;
    final m = d.height / 100;
    final low = (18.5 * m * m).toStringAsFixed(1);
    final high = (24.9 * m * m).toStringAsFixed(1);
    // A common estimate: 35 ml for every kg, in 250 ml glasses.
    final ml = d.weight * 35;
    return [
      _card('Personal Details', [
        _row('Age', '${d.age}'),
        _row('Height (cm)', _num(d.height)),
        _row('Weight (kg)', _num(d.weight)),
        _row('Sex', tr(d.sex)),
      ]),
      _card('BMI', [
        _big(bmi.toStringAsFixed(1)),
        if (adult)
          Text(bmiCategory(bmi), style: _strong)
        else
          const Text('BMI categories are for adults (18 and above).'),
      ]),
      if (adult) _card('Healthy weight', [_big('$low - $high kg')]),
      _card('Daily water', [
        _big('${(ml / 1000).toStringAsFixed(1)} L'),
        Text('${(ml / 250).round()} ${tr('glasses')}'),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const HealthWaterScreen()),
          ),
          icon: const Icon(Icons.water_drop_outlined),
          label: const Text('Add water and reminder'),
        ),
      ]),
      if (adult)
        _card('Weight goal', [
          Wrap(
            spacing: 8,
            children: [
              for (final g in _goals.keys)
                ChoiceChip(
                  label: Text(g),
                  selected: _goal == g,
                  onSelected: (_) => _setGoal(g),
                ),
            ],
          ),
          if (_goals[_goal] != null) ...[
            const SizedBox(height: 8),
            Text(_goals[_goal]!),
          ],
        ]),
      _card('Progress report', [
        Wrap(
          spacing: 8,
          children: [
            for (final p in const ['Daily', 'Weekly', 'Monthly'])
              ChoiceChip(
                label: Text(p),
                selected: _period == p,
                onSelected: (_) => setState(() => _period = p),
              ),
          ],
        ),
        const SizedBox(height: 8),
        for (final (label, kg) in reportRows(_history, _period))
          _row(label, '${kg.toStringAsFixed(1)} kg'),
      ]),
      Text(
        'These are general wellbeing tips, not medical advice. Please consult '
        'a doctor for any health condition.',
        style: TextStyle(fontSize: 12, color: AppColors.muted),
      ),
    ];
  }

  static String _num(double v) =>
      v == v.roundToDouble() ? '${v.round()}' : '$v';

  TextStyle get _strong =>
      TextStyle(fontWeight: FontWeight.w700, color: AppColors.accentDark);

  Widget _big(String text) => Text(
    text,
    style: TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.w800,
      color: AppColors.accentDark,
    ),
  );

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        Text(value, style: _strong),
      ],
    ),
  );

  Widget _card(String title, List<Widget> children) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: SoftCard(
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: _strong),
            const SizedBox(height: 6),
            ...children,
          ],
        ),
      ),
    ),
  );
}

/// The history as (label, weight), newest first. Weekly and Monthly show the
/// average weight of the week (labelled by its Monday) or of the month.
List<(String, double)> reportRows(List<BodyEntry> history, String period) {
  String two(int n) => n.toString().padLeft(2, '0');
  String label(DateTime d) {
    if (period == 'Monthly') return '${two(d.month)}/${d.year}';
    final day = period == 'Weekly'
        ? DateTime(d.year, d.month, d.day - (d.weekday - 1))
        : d;
    return '${two(day.day)}/${two(day.month)}/${day.year}';
  }

  final groups = <String, List<double>>{};
  final newest = [...history]..sort((a, b) => b.day.compareTo(a.day));
  for (final e in newest) {
    (groups[label(e.day)] ??= []).add(e.weight);
  }
  return [
    for (final g in groups.entries.take(12))
      (g.key, g.value.reduce((a, b) => a + b) / g.value.length),
  ];
}
