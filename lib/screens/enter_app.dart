import 'package:flutter/material.dart';

import 'edit_profile_screen.dart';
import 'main_shell.dart';

/// Opens the app after a successful login. A new member sees the Profile
/// page first (to complete their details), then the Home page.
Future<void> enterApp(BuildContext context, {required bool isNew}) async {
  final navigator = Navigator.of(context);
  if (isNew) {
    await navigator.push(
      MaterialPageRoute(builder: (_) => const EditProfileScreen()),
    );
  }
  if (!navigator.mounted) return;
  navigator.pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const MainShell()),
    (_) => false,
  );
}
