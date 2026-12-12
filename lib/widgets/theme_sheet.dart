import 'package:flutter/material.dart' hide Text;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../services/language_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';

/// Light or dark mode, and the colour of the app. Changes show at once.
Future<void> pickTheme(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => ListenableBuilder(
      listenable: appSettings,
      builder: (context, _) {
        Widget heading(String text) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            tr(text),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
        );

        Widget option({
          required bool selected,
          required Widget leading,
          required String label,
          required VoidCallback onTap,
        }) => Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: selected ? AppColors.mint : AppColors.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: selected ? AppColors.accent : AppColors.border,
                  width: selected ? 2 : 1,
                ),
              ),
              child: Column(
                children: [
                  leading,
                  const SizedBox(height: 6),
                  Text(
                    tr(label),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.text,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        const gap = SizedBox(width: 10);
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                heading('Mode'),
                Row(
                  children: [
                    option(
                      selected: !appSettings.darkMode,
                      leading: Icon(LucideIcons.sun, color: AppColors.accent),
                      label: 'Light',
                      onTap: () => appSettings.setDarkMode(false),
                    ),
                    gap,
                    option(
                      selected: appSettings.darkMode,
                      leading: Icon(LucideIcons.moon, color: AppColors.accent),
                      label: 'Dark',
                      onTap: () => appSettings.setDarkMode(true),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                heading('Colour'),
                Row(
                  children: [
                    for (final c in ThemeColor.values) ...[
                      if (c.index > 0) gap,
                      option(
                        selected: appSettings.themeColor == c,
                        leading: CircleAvatar(
                          radius: 14,
                          backgroundColor: HSLColor.fromAHSL(
                            1,
                            c.hue,
                            0.9,
                            0.3,
                          ).toColor(),
                        ),
                        label: c.label,
                        onTap: () => appSettings.setThemeColor(c),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
