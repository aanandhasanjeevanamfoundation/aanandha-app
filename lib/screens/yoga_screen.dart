import 'package:flutter/material.dart' hide Text;

import '../widgets/app_text.dart';

import '../theme/app_theme.dart';
import '../widgets/plain_app_bar.dart';
import '../widgets/ui.dart';

class YogaScreen extends StatelessWidget {
  const YogaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const programs = [
      ('Morning Yoga', '6:00 AM - 7:00 AM', Color(0xFFF2B35E)),
      ('Pranayama', '7:15 AM - 8:00 AM', Color(0xFF9CCB7A)),
      ('Evening Meditation', '6:30 PM - 7:30 PM', Color(0xFF7FB6D6)),
    ];
    return Scaffold(
      appBar: plainAppBar('Yoga'),
      body: ListView.separated(
        padding: const EdgeInsets.all(14),
        itemCount: programs.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, i) {
          final (title, time, color) = programs[i];
          return SoftCard(
            padding: EdgeInsets.zero,
            onTap: () => showSnack(context, '$title coming soon'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NatureArt(
                  height: 120,
                  radius: 16,
                  colors: [color, AppColors.green],
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          color: AppColors.text,
                        ),
                      ),
                      Text(
                        time,
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
