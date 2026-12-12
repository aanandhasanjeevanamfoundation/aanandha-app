import 'package:flutter/material.dart' hide Text;

import '../theme/app_theme.dart';
import 'app_text.dart';

/// A page title bar without the green colour: the page colour, a big dark
/// green title on the left, and a dark green back arrow.
AppBar plainAppBar(String title, {List<Widget>? actions}) => AppBar(
  backgroundColor: AppColors.cream,
  foregroundColor: AppColors.accentDark,
  systemOverlayStyle: AppColors.overlay,
  centerTitle: false,
  shape: const RoundedRectangleBorder(),
  actions: actions,
  title: Text(
    title,
    style: TextStyle(
      fontFamily: AppFonts.heading,
      fontSize: 24,
      fontWeight: FontWeight.w700,
      color: AppColors.accentDark,
    ),
  ),
);
