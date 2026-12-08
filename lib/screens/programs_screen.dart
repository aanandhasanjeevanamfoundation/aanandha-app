import 'package:flutter/material.dart' hide Text;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../services/language_service.dart';
import '../widgets/app_text.dart';

import 'program_detail_screen.dart';
import 'program_register_screen.dart';
import '../widgets/program_card.dart';

import '../data/mock_data.dart';
import '../services/remote_data.dart';
import '../services/rewards_service.dart';
import '../theme/app_theme.dart';
import '../widgets/plain_app_bar.dart';
import 'my_programs_screen.dart';

/// Wellness programs the member can register for, filtered by level.
class ProgramsScreen extends StatefulWidget {
  const ProgramsScreen({super.key});

  @override
  State<ProgramsScreen> createState() => _ProgramsScreenState();
}

class _ProgramsScreenState extends State<ProgramsScreen> {
  String _level = 'All';
  String _query = '';

  /// Opens the three step registration (details, pay Rs 500, done).
  void _register(ProgramItem p) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ProgramRegisterScreen(program: p)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shown = programs
        .where((p) => _level == 'All' || p.level == _level)
        .where((p) => p.title.toLowerCase().contains(_query.toLowerCase()))
        .toList();
    return ColoredBox(
      color: AppColors.cream,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: plainAppBar(
          'Programs',
          actions: [
            IconButton(
              tooltip: tr('Upcoming events'),
              icon: const Icon(LucideIcons.calendarCheck),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MyProgramsScreen()),
              ),
            ),
          ],
        ),
        body: ListenableBuilder(
          listenable: Listenable.merge([appRewards, appData]),
          builder: (context, _) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: tr('Search programs...'),
                    prefixIcon: Icon(
                      LucideIcons.search,
                      color: AppColors.muted,
                    ),
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(28)),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(28)),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 56,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  children: [
                    for (final l in programLevels)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(l),
                          selected: _level == l,
                          showCheckmark: false,
                          labelStyle: TextStyle(
                            color: _level == l ? Colors.white : AppColors.text,
                          ),
                          onSelected: (_) => setState(() => _level = l),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: shown.isEmpty
                    ? const Center(child: Text('No programs'))
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(14, 4, 14, 120),
                        itemCount: shown.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (_, i) => ProgramSeriesCard(
                          program: shown[i],
                          index: programs.indexOf(shown[i]),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  ProgramDetailScreen(program: shown[i]),
                            ),
                          ),
                          onRegister: () => _register(shown[i]),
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
