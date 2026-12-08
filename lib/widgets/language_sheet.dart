import 'package:flutter/material.dart' hide Text;

import '../services/language_service.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';

/// The list of languages, opened from the side menu and from Settings.
Future<void> pickLanguage(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.cream,
    isScrollControlled: true,
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 18, 16, 8),
              child: Text(
                'Language',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
            for (final lang in AppLanguage.values)
              ListTile(
                title: Text(lang.nativeName),
                subtitle: lang == AppLanguage.english
                    ? null
                    : Text(lang.englishName),
                trailing: lang == appLanguage.language
                    ? const Icon(Icons.check, color: AppColors.green)
                    : null,
                onTap: () {
                  Navigator.of(sheet).pop();
                  appLanguage.set(lang);
                },
              ),
          ],
        ),
      ),
    ),
  );
}
