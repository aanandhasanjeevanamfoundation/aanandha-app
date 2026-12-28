import 'package:flutter/painting.dart';

/// The pictures that slide behind "Continue Your Journey" on the Home page,
/// used in turn across the banner's slides. The second value is the part of the
/// picture to keep in view when the banner crops it. To use your own photo, put
/// it in assets/images/hero/ and write its path here.
const topBannerImages = <(String, Alignment)>[
  // Man breathing in the morning light, among trees.
  ('assets/images/hero/breathe_nature.jpg', Alignment(0, 0)),
  // Woman sitting calmly with her hands on her heart.
  ('assets/images/hero/heart_calm.jpg', Alignment(0, -0.5)),
  // Man meditating at home, picturing calm places.
  ('assets/images/hero/dream_meditation.jpg', Alignment(0, 0.5)),
  // Group meditation at sunrise.
  ('assets/images/hero/sunrise_group.jpg', Alignment(0.4, 0)),
  // Family meditating in a garden.
  ('assets/images/hero/family_garden.jpg', Alignment(0, 0.55)),
  ('assets/images/hero/meditation_1.webp', Alignment(0, -0.5)),
  ('assets/images/hero/meditation_2.webp', Alignment(0, -0.5)),
];

/// The pictures on the program cards. They are files of the app, so they always
/// show, even with no internet.
const heroImages = <String>[
  // Buddha statue with lotus flowers and a candle.
  'assets/images/hero/meditation_1.webp',
  // Group meditation beside the river.
  'assets/images/hero/meditation_2.webp',
];

/// Pictures behind the sliding Health banner: the first one for the intro
/// page, then one for each tip page.
const healthBannerImages = <String>[
  'https://images.unsplash.com/photo-1540420773420-3366772f4999?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1517836357463-d25dfeac3438?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1498837167922-ddd27525d352?auto=format&fit=crop&w=900&q=70',
];

/// One picture for each daily tip (same order as dailyTips).
const dailyTipImages = <String>[
  'https://images.unsplash.com/photo-1548839140-29a749e1cf4d?auto=format&fit=crop&w=800&q=70',
  'https://images.unsplash.com/photo-1506126613408-eca07ce68773?auto=format&fit=crop&w=800&q=70',
  'https://images.unsplash.com/photo-1470252649378-9c29740c9fa8?auto=format&fit=crop&w=800&q=70',
  'https://images.unsplash.com/photo-1476480862126-209bfaa8edc8?auto=format&fit=crop&w=800&q=70',
  'https://images.unsplash.com/photo-1541781774459-bb2af2f05b55?auto=format&fit=crop&w=800&q=70',
  'https://images.unsplash.com/photo-1545205597-3d9d02c29597?auto=format&fit=crop&w=800&q=70',
  'https://images.unsplash.com/photo-1499209974431-9dddcece7f88?auto=format&fit=crop&w=800&q=70',
];

/// One picture for each "How to Eat" tip (same order as eatingTips).
const eatingTipImages = <String>[
  'https://images.unsplash.com/photo-1505576399279-565b52d4ac71?auto=format&fit=crop&w=600&q=70',
  'https://images.unsplash.com/photo-1593560704563-f176a2eb61db?auto=format&fit=crop&w=600&q=70',
  'https://images.unsplash.com/photo-1540420773420-3366772f4999?auto=format&fit=crop&w=600&q=70',
  'https://images.unsplash.com/photo-1610832958506-aa56368176cf?auto=format&fit=crop&w=600&q=70',
  'https://images.unsplash.com/photo-1548839140-29a749e1cf4d?auto=format&fit=crop&w=600&q=70',
  'https://images.unsplash.com/photo-1515543237350-b3eea1ec8082?auto=format&fit=crop&w=600&q=70',
];

/// One picture for each meal of the food plan (same order as mealPlan).
const mealImages = <String>[
  'https://images.unsplash.com/photo-1548839140-29a749e1cf4d?auto=format&fit=crop&w=600&q=70',
  'https://images.unsplash.com/photo-1533089860892-a7c6f0a88666?auto=format&fit=crop&w=600&q=70',
  'https://images.unsplash.com/photo-1490474418585-ba9bad8fd0ea?auto=format&fit=crop&w=600&q=70',
  'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?auto=format&fit=crop&w=600&q=70',
  'https://images.unsplash.com/photo-1559181567-c3190ca9959b?auto=format&fit=crop&w=600&q=70',
  'https://images.unsplash.com/photo-1547592166-23ac45744acd?auto=format&fit=crop&w=600&q=70',
];

/// Photos for the meal cards on the Health page. The four lists have no photo
/// in common, so on any day breakfast, lunch, dinner and the veg protein card
/// all show different pictures. Each photo was checked to match its meal.

/// Breakfast photos (idli, vada, egg toast, breakfast bowls, berries, fruit).
const breakfastPhotos = <String>[
  'https://images.unsplash.com/photo-1589301760014-d929f3979dbc?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1630383249896-424e482df921?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1533089860892-a7c6f0a88666?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1494390248081-4e521a5940db?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1482049016688-2d3e1b311543?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1493770348161-369560ae357d?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1490474418585-ba9bad8fd0ea?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1525351484163-7529414344d8?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1502741338009-cac2772e18bc?auto=format&fit=crop&w=900&q=70',
];

/// Lunch photos (rice, curries, big bowls and salads).
const lunchPhotos = <String>[
  'https://images.unsplash.com/photo-1585937421612-70a008356fbe?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1593560704563-f176a2eb61db?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1596797038530-2c107229654b?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1498837167922-ddd27525d352?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1511690743698-d9d85f2fbf38?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1540189549336-e6e99c3679fe?auto=format&fit=crop&w=900&q=70',
];

/// Dinner photos (soup, light bowls and vegetables).
const dinnerPhotos = <String>[
  'https://images.unsplash.com/photo-1547592166-23ac45744acd?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1484980972926-edee96e0960d?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1567188040759-fb8a883dc6d8?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1540420773420-3366772f4999?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1543362906-acfc16c67564?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1574316071802-0d684efa7bf5?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1476718406336-bb5a9690ee2a?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1543339308-43e59d6b73a6?auto=format&fit=crop&w=900&q=70',
];

/// Veg protein photos (chickpeas, salad jar, nuts, paneer curry).
const proteinPhotos = <String>[
  'https://images.unsplash.com/photo-1515543237350-b3eea1ec8082?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1505576399279-565b52d4ac71?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1517093602195-b40af9688b46?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1631452180519-c014fe946bc7?auto=format&fit=crop&w=900&q=70',
  'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?auto=format&fit=crop&w=900&q=70',
];

/// The picture on each slide of the "Connect with Our Family" banner on the
/// Community page (one per slide). They are files of the app, so they always
/// show, even with no internet. To use your own photo, put it in
/// assets/images/community/ and write its path here.
const communityImages = <String>[
  'assets/images/mudra/mudra_11.webp',
  'assets/images/mudra/mudra_12.webp',
  'assets/images/mudra/mudra_7.webp',
];
