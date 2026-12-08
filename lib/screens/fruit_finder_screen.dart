import 'package:flutter/material.dart' hide Text;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../services/language_service.dart';
import '../data/fruits.dart';
import '../theme/app_theme.dart';
import '../widgets/app_text.dart';

/// Find a fruit by name or by a health goal and see its benefit.
/// Nothing is added or saved: it is only a guide.
class FruitFinderScreen extends StatefulWidget {
  const FruitFinderScreen({super.key});

  @override
  State<FruitFinderScreen> createState() => _FruitFinderScreenState();
}

class _FruitFinderScreenState extends State<FruitFinderScreen> {
  final _search = TextEditingController();
  var _goal = 'All';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Fruit> get _found {
    final q = _search.text.trim().toLowerCase();
    return [
      for (final f in fruits)
        if ((_goal == 'All' || f.goals.contains(_goal)) &&
            (q.isEmpty ||
                f.name.toLowerCase().contains(q) ||
                f.benefit.toLowerCase().contains(q) ||
                f.goals.any((g) => g.toLowerCase().contains(q))))
          f,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final found = _found;
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Find a Fruit',
          style: TextStyle(
            fontFamily: AppFonts.heading,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          _searchBox(),
          const SizedBox(height: 14),
          _goalChips(),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  _goal == 'All' ? 'All fruits' : 'Good for $_goal',
                  style: const TextStyle(
                    fontFamily: AppFonts.heading,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
              ),
              Text(
                '${found.length} found',
                style: const TextStyle(fontSize: 13, color: AppColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (found.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  'No fruit found. Try another name or goal.',
                  style: TextStyle(fontSize: 15, color: AppColors.muted),
                ),
              ),
            )
          else
            for (final f in found) ...[
              _fruitCard(f),
              const SizedBox(height: 10),
            ],
          const SizedBox(height: 8),
          const Text(
            'Values are per 100 g and general. Not medical advice.',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }

  Widget _searchBox() {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: AppColors.softShadow,
      ),
      child: TextField(
        controller: _search,
        onChanged: (_) => setState(() {}),
        textInputAction: TextInputAction.search,
        cursorColor: AppColors.green,
        style: const TextStyle(fontSize: 15),
        decoration: InputDecoration(
          hintText: tr('Search a fruit or a goal...'),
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
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(28),
            borderSide: const BorderSide(color: AppColors.green, width: 1.6),
          ),
        ),
      ),
    );
  }

  /// "What do you need?" health goal pills that slide sideways.
  Widget _goalChips() {
    final goals = <(String, IconData, Color)>[
      ('All', LucideIcons.layoutGrid, AppColors.green),
      ...fruitGoals,
    ];
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: goals.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final (name, icon, _) = goals[i];
          const tint = AppColors.green;
          final on = _goal == name;
          return GestureDetector(
            onTap: () => setState(() => _goal = name),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.fromLTRB(8, 0, 16, 0),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? tint : Colors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: AppColors.softShadow,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: on ? Colors.white : tint.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 15, color: tint),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                      color: on ? Colors.white : AppColors.text,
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

  Widget _fruitCard(Fruit f) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.softShadow,
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.asset(
              f.image,
              width: 76,
              height: 76,
              fit: BoxFit.cover,
              cacheWidth: 300,
              errorBuilder: (_, _, _) => Container(
                width: 76,
                height: 76,
                color: AppColors.green.withValues(alpha: 0.15),
                child: Icon(
                  LucideIcons.apple,
                  size: 30,
                  color: AppColors.green,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  f.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.greenDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  f.benefit,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.3,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
