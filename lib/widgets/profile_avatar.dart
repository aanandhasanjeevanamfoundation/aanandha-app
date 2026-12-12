import 'dart:io';

import 'package:flutter/material.dart' hide Text;

import 'app_text.dart';

import '../services/profile_service.dart';
import '../theme/app_theme.dart';

/// Round profile picture. Shows the saved photo, otherwise the member's
/// initials, otherwise a person icon.
class ProfileAvatar extends StatelessWidget {
  ProfileAvatar({
    super.key,
    this.radius = 44,
    Color? background,
    this.foreground = Colors.white,
  }) : _background = background;

  final double radius;
  Color get background => _background ?? AppColors.green;
  final Color? _background;
  final Color foreground;

  static String initialsOf(UserProfile p) {
    String first(String s) => s.trim().isEmpty ? '' : s.trim()[0].toUpperCase();
    return '${first(p.firstName)}${first(p.lastName)}';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appProfile,
      builder: (context, _) {
        final path = appProfile.photoPath;
        final initials = initialsOf(appProfile);
        return CircleAvatar(
          radius: radius,
          backgroundColor: background,
          backgroundImage: path.isEmpty ? null : FileImage(File(path)),
          child: path.isNotEmpty
              ? null
              : initials.isNotEmpty
              ? Text(
                  initials,
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    color: foreground,
                    fontSize: radius * 0.8,
                    fontWeight: FontWeight.w700,
                  ),
                )
              : Icon(Icons.person, size: radius * 1.1, color: foreground),
        );
      },
    );
  }
}
