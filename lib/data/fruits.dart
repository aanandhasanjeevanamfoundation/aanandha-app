import '../theme/app_theme.dart';
import 'package:flutter/material.dart' show Color, IconData;
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// A fruit the member can find and add to today's plate.
/// Values are rounded, per 100 g, and general (not medical advice).
class Fruit {
  const Fruit({
    required this.name,
    required this.image,
    required this.color,
    required this.kcal,
    required this.fibre,
    required this.vitC,
    required this.benefit,
    required this.goals,
  });

  final String name, image, benefit;

  /// The fruit's own colour, used for its card and highlights.
  final Color color;
  final int kcal;

  /// Grams of fibre and milligrams of vitamin C per 100 g.
  final double fibre, vitC;

  /// Health goals this fruit helps with (see [fruitGoals]).
  final List<String> goals;
}

/// The health goals shown as filter chips: (name, icon, color).
final fruitGoals = <(String, IconData, Color)>[
  ('Immunity', LucideIcons.shieldCheck, AppColors.tint(const Color(0xFF2E8B3A))),
  ('Heart', LucideIcons.heartPulse, Color(0xFFD64545)),
  ('Digestion', LucideIcons.leaf, AppColors.tint(const Color(0xFF6A9A1F))),
  ('Weight', LucideIcons.scale, Color(0xFF1F7A7A)),
  ('Skin', LucideIcons.sparkles, Color(0xFFB7791F)),
  ('Energy', LucideIcons.zap, Color(0xFFE08A00)),
  ('Diabetes friendly', LucideIcons.droplet, Color(0xFF8A5BB0)),
];

final fruits = <Fruit>[
  Fruit(
    name: 'Apple',
    image: 'assets/images/fruits/apple.webp',
    color: Color(0xFFC62828),
    kcal: 52,
    fibre: 2.4,
    vitC: 5,
    benefit: 'Fibre and antioxidants for the heart and gut.',
    goals: ['Heart', 'Digestion', 'Weight', 'Diabetes friendly'],
  ),
  Fruit(
    name: 'Banana',
    image: 'assets/images/fruits/banana.webp',
    color: Color(0xFFE0A800),
    kcal: 89,
    fibre: 2.6,
    vitC: 9,
    benefit: 'Potassium and quick energy before a walk or class.',
    goals: ['Energy', 'Heart', 'Digestion'],
  ),
  Fruit(
    name: 'Orange',
    image: 'assets/images/fruits/orange.webp',
    color: Color(0xFFEF6C00),
    kcal: 47,
    fibre: 2.4,
    vitC: 53,
    benefit: 'Vitamin C that helps the body fight colds.',
    goals: ['Immunity', 'Skin', 'Weight'],
  ),
  Fruit(
    name: 'Papaya',
    image: 'assets/images/fruits/papaya.webp',
    color: Color(0xFFF57C00),
    kcal: 43,
    fibre: 1.7,
    vitC: 61,
    benefit: 'Soft on the stomach and good for digestion.',
    goals: ['Digestion', 'Immunity', 'Skin', 'Weight'],
  ),
  Fruit(
    name: 'Guava',
    image: 'assets/images/fruits/guava.webp',
    color: Color(0xFFD81B60),
    kcal: 68,
    fibre: 5.4,
    vitC: 228,
    benefit: 'One of the richest fruits in vitamin C and fibre.',
    goals: ['Immunity', 'Digestion', 'Diabetes friendly'],
  ),
  Fruit(
    name: 'Pomegranate',
    image: 'assets/images/fruits/pomegranate.webp',
    color: Color(0xFFB71C1C),
    kcal: 83,
    fibre: 4,
    vitC: 10,
    benefit: 'Antioxidants that support the heart and blood.',
    goals: ['Heart', 'Skin', 'Energy'],
  ),
  Fruit(
    name: 'Watermelon',
    image: 'assets/images/fruits/watermelon.webp',
    color: Color(0xFFE53950),
    kcal: 30,
    fibre: 0.4,
    vitC: 8,
    benefit: 'Mostly water. Cooling and light in hot weather.',
    goals: ['Weight', 'Heart'],
  ),
  Fruit(
    name: 'Grapes',
    image: 'assets/images/fruits/grapes.webp',
    color: Color(0xFF6A4C93),
    kcal: 69,
    fibre: 0.9,
    vitC: 4,
    benefit: 'Natural sugar for energy with skin-friendly antioxidants.',
    goals: ['Energy', 'Skin', 'Heart'],
  ),
  Fruit(
    name: 'Pineapple',
    image: 'assets/images/fruits/pineapple.webp',
    color: Color(0xFFC79100),
    kcal: 50,
    fibre: 1.4,
    vitC: 48,
    benefit: 'Vitamin C and an enzyme that helps digest food.',
    goals: ['Immunity', 'Digestion'],
  ),
  Fruit(
    name: 'Mango',
    image: 'assets/images/fruits/mango.webp',
    color: Color(0xFFF5A623),
    kcal: 60,
    fibre: 1.6,
    vitC: 36,
    benefit: 'Vitamin A and C. Enjoy a small slice in season.',
    goals: ['Immunity', 'Skin', 'Energy'],
  ),
  Fruit(
    name: 'Strawberry',
    image: 'assets/images/fruits/strawberry.webp',
    color: Color(0xFFD6284A),
    kcal: 32,
    fibre: 2,
    vitC: 59,
    benefit: 'Low in sugar, high in vitamin C and antioxidants.',
    goals: ['Immunity', 'Heart', 'Skin', 'Weight', 'Diabetes friendly'],
  ),
  Fruit(
    name: 'Kiwi',
    image: 'assets/images/fruits/kiwi.webp',
    color: AppColors.tint(const Color(0xFF5E9C3A)),
    kcal: 61,
    fibre: 3,
    vitC: 93,
    benefit: 'More vitamin C than an orange, and gentle on digestion.',
    goals: ['Immunity', 'Digestion', 'Skin'],
  ),
  Fruit(
    name: 'Pear',
    image: 'assets/images/fruits/pear.webp',
    color: AppColors.tint(const Color(0xFF8FA82A)),
    kcal: 57,
    fibre: 3.1,
    vitC: 4,
    benefit: 'High in fibre. Keeps you full for longer.',
    goals: ['Digestion', 'Weight', 'Diabetes friendly'],
  ),
  Fruit(
    name: 'Sweet lime',
    image: 'assets/images/fruits/sweet_lime.webp',
    color: AppColors.tint(const Color(0xFF7CA800)),
    kcal: 43,
    fibre: 0.5,
    vitC: 50,
    benefit: 'Refreshing vitamin C. Eat the fruit, not just the juice.',
    goals: ['Immunity', 'Skin'],
  ),
  Fruit(
    name: 'Coconut water',
    image: 'assets/images/fruits/coconut_water.webp',
    color: Color(0xFF8D6E63),
    kcal: 19,
    fibre: 1.1,
    vitC: 2,
    benefit: 'Natural electrolytes to rehydrate after yoga.',
    goals: ['Energy', 'Weight'],
  ),
  Fruit(
    name: 'Jamun',
    image: 'assets/images/fruits/jamun.webp',
    color: Color(0xFF5B2A86),
    kcal: 62,
    fibre: 0.6,
    vitC: 14,
    benefit: 'A traditional fruit for steady blood sugar.',
    goals: ['Diabetes friendly', 'Digestion', 'Heart'],
  ),
];
