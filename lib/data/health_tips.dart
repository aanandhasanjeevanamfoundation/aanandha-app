import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// A short piece of health advice with an icon.
class HealthTip {
  const HealthTip(this.icon, this.title, this.text);

  final IconData icon;
  final String title, text;
}

/// One tip for every day; it changes at midnight and repeats after the list.
const dailyTips = <HealthTip>[
  HealthTip(
    LucideIcons.glassWater,
    'Start with water',
    'Drink a glass of warm water after you wake up, before tea or coffee.',
  ),
  HealthTip(
    LucideIcons.wind,
    'Breathe slowly',
    'Breathe in for 4 counts and out for 6, five times. It calms the mind.',
  ),
  HealthTip(
    LucideIcons.sunMedium,
    'Morning sunlight',
    'Spend 10 minutes in gentle morning light. It helps sleep and mood.',
  ),
  HealthTip(
    LucideIcons.footprints,
    'Walk after meals',
    'A slow 10 minute walk after lunch or dinner helps digestion.',
  ),
  HealthTip(
    LucideIcons.moon,
    'Sleep on time',
    'Keep a fixed bedtime and put the phone away 30 minutes before.',
  ),
  HealthTip(
    LucideIcons.brain,
    'Five quiet minutes',
    'Sit quietly with your eyes closed and watch your breath for 5 minutes.',
  ),
  HealthTip(
    LucideIcons.heart,
    'Be thankful',
    'Think of three things you are grateful for before you sleep.',
  ),
];

/// A simple day of eating, explained meal by meal.
const mealPlan = <HealthTip>[
  HealthTip(
    LucideIcons.sunrise,
    'On waking (6 - 7 AM)',
    'Drink a glass of warm water. It wakes up the stomach and helps '
        'digestion. Wait about 30 minutes before tea or coffee.',
  ),
  HealthTip(
    LucideIcons.croissant,
    'Breakfast (8 - 9 AM)',
    'Eat a proper breakfast: idli, dosa, upma, ragi porridge or oats with '
        'some protein such as sambar or sprouts. A fruit on the side '
        'gives energy for the morning. Do not skip it.',
  ),
  HealthTip(
    LucideIcons.banana,
    'Mid morning (11 AM)',
    'If you feel hungry, have one fruit, a handful of nuts or buttermilk '
        'instead of biscuits or tea with sugar.',
  ),
  HealthTip(
    LucideIcons.utensils,
    'Lunch (1 - 2 PM)',
    'This is the biggest meal, because digestion is strongest at noon. Half '
        'a plate of vegetables, a quarter of rice or millets and a quarter of '
        'dal or curd. End with a little curd or buttermilk.',
  ),
  HealthTip(
    LucideIcons.cookie,
    'Evening (4 - 5 PM)',
    'Have a light snack: sundal, roasted channa, fruit or a small cup of '
        'tea. Avoid fried snacks and sweets most days.',
  ),
  HealthTip(
    LucideIcons.soup,
    'Dinner (7 - 8 PM)',
    'Keep it light and early: soft food like idli, chapati with vegetables, '
        'or a soup. A heavy dinner disturbs sleep. Take a slow walk after.',
  ),
];

/// A healthy food with a photo, why it is good and how to eat it.
class HealthyFood {
  const HealthyFood(this.name, this.benefit, this.how, this.image);

  final String name, benefit, how, image;
}

/// Everyday foods that are good for the body, each with its own photo.
const healthyFoods = <HealthyFood>[
  HealthyFood(
    'Green leafy vegetables',
    'Rich in iron, calcium and fibre. Good for blood, bones and digestion.',
    'Spinach, keerai or drumstick leaves in kootu, poriyal or dal, '
        'a few times a week.',
    'https://images.unsplash.com/photo-1574316071802-0d684efa7bf5?auto=format&fit=crop&w=600&q=70',
  ),
  HealthyFood(
    'Fresh vegetables',
    'Give vitamins, minerals and fibre with very few calories.',
    'Fill half your plate: beans, carrot, broccoli, gourds. Lightly cook '
        'them so the goodness stays.',
    'https://images.unsplash.com/photo-1557844352-761f2565b576?auto=format&fit=crop&w=600&q=70',
  ),
  HealthyFood(
    'Seasonal fruits',
    'Natural sweetness with vitamins, water and fibre.',
    'Eat the whole fruit, not the juice. Have one or two fruits a day, '
        'between meals.',
    'https://images.unsplash.com/photo-1610832958506-aa56368176cf?auto=format&fit=crop&w=600&q=70',
  ),
  HealthyFood(
    'Apple',
    'Fibre and antioxidants that keep the heart and gut healthy.',
    'Eat it with the skin, washed well, as a mid morning snack.',
    'https://images.unsplash.com/photo-1568702846914-96b305d2aaeb?auto=format&fit=crop&w=600&q=70',
  ),
  HealthyFood(
    'Berries',
    'Full of antioxidants that protect the body and skin.',
    'A small bowl on its own or mixed into curd or oats.',
    'https://images.unsplash.com/photo-1464965911861-746a04b4bca6?auto=format&fit=crop&w=600&q=70',
  ),
  HealthyFood(
    'Avocado',
    'Healthy fats that are good for the heart and keep you full.',
    'Half a fruit on toast, in a salad or blended into a smoothie.',
    'https://images.unsplash.com/photo-1523049673857-eb18f1d7b578?auto=format&fit=crop&w=600&q=70',
  ),
  HealthyFood(
    'Tomato',
    'Vitamin C and lycopene, good for the heart and skin.',
    'Raw in salad, or in rasam and sambar.',
    'https://images.unsplash.com/photo-1606923829579-0cb981a83e2e?auto=format&fit=crop&w=600&q=70',
  ),
  HealthyFood(
    'Chickpeas and sprouts',
    'Plant protein and fibre for strength and steady energy.',
    'Sundal, sprouts salad or a handful of roasted channa as a snack.',
    'https://images.unsplash.com/photo-1515543237350-b3eea1ec8082?auto=format&fit=crop&w=600&q=70',
  ),
  HealthyFood(
    'Colourful salad',
    'Raw vegetables keep all their vitamins and help digestion.',
    'Eat a bowl before lunch or dinner. More colours means more nutrients.',
    'https://images.unsplash.com/photo-1540420773420-3366772f4999?auto=format&fit=crop&w=600&q=70',
  ),
  HealthyFood(
    'Pineapple',
    'Vitamin C and an enzyme that helps digestion.',
    'A few fresh slices after a meal.',
    'https://images.unsplash.com/photo-1550258987-190a2d41a8ba?auto=format&fit=crop&w=600&q=70',
  ),
  HealthyFood(
    'Honey',
    'A natural sweet with antioxidants, better than white sugar.',
    'A teaspoon in warm water or on porridge. Do not give to babies '
        'under one year.',
    'https://images.unsplash.com/photo-1587049352851-8d4e89133924?auto=format&fit=crop&w=600&q=70',
  ),
  HealthyFood(
    'Home cooked meals',
    'Fresh rice, dal and curry with little oil and salt are the base of '
        'good health.',
    'Cook at home most days and eat it while it is warm.',
    'https://images.unsplash.com/photo-1593560704563-f176a2eb61db?auto=format&fit=crop&w=600&q=70',
  ),
];

/// What to eat on one day of the week.
class DayMenu {
  const DayMenu(
    this.day,
    this.theme,
    this.why,
    this.image,
    this.breakfast,
    this.lunch,
    this.dinner,
  );

  /// [theme] is the short title for the day, [why] explains the idea of the
  /// day and [image] is the cover photo.
  final String day, theme, why, image, breakfast, lunch, dinner;
}

/// A menu for each day, Monday first (matches DateTime.weekday - 1).
const weeklyMenu = <DayMenu>[
  DayMenu(
    'Monday',
    'Fresh Start',
    'Begin the week light and fresh. Vegetables and salad clean up the '
        'stomach after the weekend and give steady energy.',
    'https://images.unsplash.com/photo-1540420773420-3366772f4999?auto=format&fit=crop&w=900&q=70',
    'Idli with sambar and coconut chutney, one fruit.',
    'Rice or millets, dal, keerai poriyal, a bowl of salad, buttermilk.',
    'Vegetable soup and two chapati with a vegetable curry.',
  ),
  DayMenu(
    'Tuesday',
    'Fruit Day',
    'Fruits give natural sugar, vitamins and water. Eat them whole, as a '
        'snack between meals, instead of biscuits.',
    'https://images.unsplash.com/photo-1610832958506-aa56368176cf?auto=format&fit=crop&w=900&q=70',
    'Ragi porridge with a handful of nuts and a fruit.',
    'Brown rice, sambar, beans poriyal, curd.',
    'Dosa with tomato chutney and sprouts.',
  ),
  DayMenu(
    'Wednesday',
    'Green Power',
    'Green leafy vegetables are rich in iron and calcium. They keep blood '
        'and bones strong.',
    'https://images.unsplash.com/photo-1574316071802-0d684efa7bf5?auto=format&fit=crop&w=900&q=70',
    'Vegetable upma and a banana.',
    'Rice, rasam, keerai kootu or drumstick leaves, salad.',
    'Pongal with sambar, kept light.',
  ),
  DayMenu(
    'Thursday',
    'Protein Day',
    'Dal, sprouts, paneer or tofu build muscle and keep you full for longer. '
        'Pair them with vegetables.',
    'https://images.unsplash.com/photo-1515543237350-b3eea1ec8082?auto=format&fit=crop&w=900&q=70',
    'Oats with milk, seeds and fruit.',
    'Millet rice, dal curry, spinach poriyal, buttermilk.',
    'Chapati with mixed vegetable kurma and a sundal.',
  ),
  DayMenu(
    'Friday',
    'Colour Day',
    'Eat many colours: red tomato, orange carrot, green beans, purple '
        'cabbage. Each colour brings different nutrients.',
    'https://images.unsplash.com/photo-1557844352-761f2565b576?auto=format&fit=crop&w=900&q=70',
    'Dosa with sambar and a glass of buttermilk.',
    'Rice, dal, carrot beans poriyal, brinjal curry, curd, salad.',
    'Vegetable soup and a sprouts salad.',
  ),
  DayMenu(
    'Saturday',
    'Good Fats',
    'Nuts, seeds, avocado and a little coconut or ghee give healthy fats '
        'for the heart and brain. Keep portions small.',
    'https://images.unsplash.com/photo-1523049673857-eb18f1d7b578?auto=format&fit=crop&w=900&q=70',
    'Pesarattu or adai with chutney and a fruit.',
    'Rice, sambar, cabbage poriyal, rasam, curd, a few almonds.',
    'Idli or two chapati with a light dal.',
  ),
  DayMenu(
    'Sunday',
    'Home Meal',
    'Cook a proper meal at home and eat it slowly with family. Keep dinner '
        'light and early so the body can rest.',
    'https://images.unsplash.com/photo-1593560704563-f176a2eb61db?auto=format&fit=crop&w=900&q=70',
    'Idli or appam with vegetable stew and a fruit.',
    'Rice, dal, a vegetable curry, big salad, buttermilk.',
    'Light khichdi with curd, finished early.',
  ),
];

/// Today's menu from [weeklyMenu].
DayMenu menuOfTheDay([DateTime? now]) =>
    weeklyMenu[((now ?? DateTime.now()).weekday - 1) % weeklyMenu.length];

/// The healthy food to feature today; it changes every day.
HealthyFood foodOfTheDay([DateTime? now]) {
  final d = now ?? DateTime.now();
  final day = d.difference(DateTime(d.year)).inDays;
  return healthyFoods[day % healthyFoods.length];
}

/// How to eat: habits that matter as much as what is on the plate.
const eatingTips = <HealthTip>[
  HealthTip(
    LucideIcons.clock,
    'Eat at fixed times',
    'Have breakfast, lunch and dinner at about the same time every day. '
        'Keep dinner light and finish 2 to 3 hours before sleep.',
  ),
  HealthTip(
    LucideIcons.timer,
    'Sit down and eat slowly',
    'Chew each bite well and put the phone away. Slow eating helps you stop '
        'when you are full.',
  ),
  HealthTip(
    LucideIcons.salad,
    'Fill half your plate with vegetables',
    'Keep one quarter for grains like rice or millets and one quarter for '
        'dal, curd, paneer or other protein.',
  ),
  HealthTip(
    LucideIcons.sprout,
    'Choose fresh over packaged',
    'Eat fruit, nuts and home cooked food. Keep sugar, fried snacks and '
        'cold drinks for rare days.',
  ),
  HealthTip(
    LucideIcons.droplet,
    'Drink water through the day',
    'Sip water between meals, not a lot during a meal. Most people need '
        'about 2 to 3 litres a day.',
  ),
  HealthTip(
    LucideIcons.scale,
    'Eat until 80% full',
    'Stop before you feel heavy. If you have a health condition, follow '
        'your doctor or dietitian first.',
  ),
];

/// Small daily habits that build a healthy life.
const habitTips = <HealthTip>[
  HealthTip(
    LucideIcons.bike,
    'Move every day',
    '30 minutes of yoga, stretching or walking keeps the body flexible.',
  ),
  HealthTip(
    LucideIcons.bedDouble,
    'Rest well',
    '7 to 8 hours of sleep helps the body heal and the mind stay clear.',
  ),
  HealthTip(
    LucideIcons.flower2,
    'Calm the mind',
    'Meditation and breathing lower stress. Even 10 minutes helps.',
  ),
  HealthTip(
    LucideIcons.users,
    'Stay connected',
    'Talk to family and friends. Good company is part of good health.',
  ),
];

/// Today's tip from [dailyTips].
HealthTip tipOfTheDay([DateTime? now]) {
  final d = now ?? DateTime.now();
  final day = d.difference(DateTime(d.year)).inDays;
  return dailyTips[day % dailyTips.length];
}

/// One step of the daily routine. When [meal] is 'breakfast', 'lunch' or
/// 'dinner' the screen adds today's menu for that meal after [text].
class RoutineStep {
  const RoutineStep(this.time, this.icon, this.title, this.text, {this.meal});

  final String time, title, text;
  final IconData icon;
  final String? meal;
}

/// A full day, from waking up to sleep. Meals are marked so they stand out.
const dailyRoutine = <RoutineStep>[
  RoutineStep(
    '6:00 AM',
    LucideIcons.sunrise,
    'Wake up',
    'Drink a glass of warm water. Wait 30 minutes before tea or coffee.',
  ),
  RoutineStep(
    '6:30 AM',
    LucideIcons.bike,
    'Move your body',
    '20 to 30 minutes of walking, yoga or stretching, then a few minutes of '
        'slow breathing.',
  ),
  RoutineStep(
    '8:00 AM',
    LucideIcons.croissant,
    'Breakfast',
    'Do not skip it.',
    meal: 'breakfast',
  ),
  RoutineStep(
    '11:00 AM',
    LucideIcons.banana,
    'Mid morning snack',
    'One fruit, a handful of nuts or buttermilk. Drink water.',
  ),
  RoutineStep(
    '1:00 PM',
    LucideIcons.utensils,
    'Lunch',
    'The biggest meal of the day.',
    meal: 'lunch',
  ),
  RoutineStep(
    '1:45 PM',
    LucideIcons.footprints,
    'Short walk',
    'Walk slowly for 10 minutes after lunch to help digestion.',
  ),
  RoutineStep(
    '4:30 PM',
    LucideIcons.cookie,
    'Evening snack',
    'Sundal, roasted channa or a fruit. Avoid fried snacks and sweets.',
  ),
  RoutineStep(
    '6:30 PM',
    LucideIcons.flower2,
    'Calm time',
    '10 minutes of meditation, prayer or quiet sitting. Put work away.',
  ),
  RoutineStep(
    '7:30 PM',
    LucideIcons.soup,
    'Dinner',
    'Keep it light and finish 2 to 3 hours before sleep.',
    meal: 'dinner',
  ),
  RoutineStep(
    '8:15 PM',
    LucideIcons.footprints,
    'Slow walk',
    'A relaxed 10 minute walk. Drink a little warm water.',
  ),
  RoutineStep(
    '9:30 PM',
    LucideIcons.smartphone,
    'Phone away',
    'Switch off screens, dim the lights and think of three things you are '
        'thankful for.',
  ),
  RoutineStep(
    '10:00 PM',
    LucideIcons.moon,
    'Sleep',
    'Go to bed at the same time every night for 7 to 8 hours of sleep.',
  ),
];

/// Vegetarian protein foods, rotating by the date, with how to eat it.
const vegProteins = <HealthTip>[
  HealthTip(
    LucideIcons.wheat,
    'Dal (toor or moong)',
    'A bowl of dal at lunch with rice or millets. About 7 g of protein in a '
        'cup.',
  ),
  HealthTip(
    LucideIcons.sprout,
    'Sprouts',
    'Green gram or horse gram sprouts as a salad or sundal. Easy to digest.',
  ),
  HealthTip(
    LucideIcons.milk,
    'Paneer or curd',
    '50 to 100 g paneer in a curry or a bowl of curd. Good protein and '
        'calcium.',
  ),
  HealthTip(
    LucideIcons.bean,
    'Chickpeas (channa)',
    'Boiled channa as sundal or in a curry. Protein plus plenty of fibre.',
  ),
  HealthTip(
    LucideIcons.leaf,
    'Soya chunks or tofu',
    'A small handful of soya chunks in a curry. Very high in protein.',
  ),
  HealthTip(
    LucideIcons.nut,
    'Peanuts and nuts',
    'A small handful of roasted peanuts or almonds as a snack.',
  ),
  HealthTip(
    LucideIcons.soup,
    'Rajma or lobia',
    'Rajma or black eyed peas curry with rice. A full protein meal.',
  ),
];

/// Today's veg protein from [vegProteins].
HealthTip vegProteinOfTheDay([DateTime? now]) =>
    vegProteins[(((now ?? DateTime.now()).difference(
          DateTime((now ?? DateTime.now()).year),
        )).inDays) %
        vegProteins.length];

/// Approximate nutrition values per 100 g (a plate for home cooked meals) for
/// each [healthyFoods] entry, keyed by its name: Energy, Protein, Fibre and
/// one extra nutrient. Values are rounded and general, not medical advice.
const foodValues = <String, List<(String, String)>>{
  'Green leafy vegetables': [
    ('Energy', '23 kcal'),
    ('Protein', '2.9 g'),
    ('Fibre', '2.2 g'),
    ('Iron', '2.7 mg'),
  ],
  'Fresh vegetables': [
    ('Energy', '35 kcal'),
    ('Protein', '2.8 g'),
    ('Fibre', '2.6 g'),
    ('Vitamin C', '89 mg'),
  ],
  'Seasonal fruits': [
    ('Energy', '60 kcal'),
    ('Protein', '0.8 g'),
    ('Fibre', '2 g'),
    ('Vitamin C', '30 mg'),
  ],
  'Apple': [
    ('Energy', '52 kcal'),
    ('Protein', '0.3 g'),
    ('Fibre', '2.4 g'),
    ('Vitamin C', '5 mg'),
  ],
  'Berries': [
    ('Energy', '32 kcal'),
    ('Protein', '0.7 g'),
    ('Fibre', '2 g'),
    ('Vitamin C', '59 mg'),
  ],
  'Avocado': [
    ('Energy', '160 kcal'),
    ('Protein', '2 g'),
    ('Fibre', '6.7 g'),
    ('Healthy fat', '15 g'),
  ],
  'Tomato': [
    ('Energy', '18 kcal'),
    ('Protein', '0.9 g'),
    ('Fibre', '1.2 g'),
    ('Vitamin C', '14 mg'),
  ],
  'Chickpeas and sprouts': [
    ('Energy', '164 kcal'),
    ('Protein', '8.9 g'),
    ('Fibre', '7.6 g'),
    ('Iron', '2.9 mg'),
  ],
  'Colourful salad': [
    ('Energy', '25 kcal'),
    ('Protein', '1.2 g'),
    ('Fibre', '2 g'),
    ('Vitamin C', '20 mg'),
  ],
  'Pineapple': [
    ('Energy', '50 kcal'),
    ('Protein', '0.5 g'),
    ('Fibre', '1.4 g'),
    ('Vitamin C', '48 mg'),
  ],
  'Honey': [
    ('Energy', '304 kcal'),
    ('Protein', '0.3 g'),
    ('Fibre', '0 g'),
    ('Sugar', '82 g'),
  ],
  'Home cooked meals': [
    ('Energy', '450 kcal'),
    ('Protein', '15 g'),
    ('Fibre', '8 g'),
    ('Carbs', '70 g'),
  ],
};

/// One meal of the monthly menu: what to eat, then its approximate nutrition
/// (kcal, protein g, carbs g, fibre g). Rounded and general, not medical advice.
typedef MonthMeal = (String, int, int, int, int);

/// 31 different breakfasts, one for each date of the month (1st first), so the
/// food is not the same every week.
const monthBreakfast = <MonthMeal>[
  ('Idli (3) with sambar and coconut chutney.', 330, 10, 60, 6),
  ('Ragi dosa with tomato chutney.', 290, 8, 50, 6),
  ('Vegetable upma with a banana.', 340, 7, 62, 5),
  ('Oats with milk, seeds and a fruit.', 360, 14, 52, 8),
  ('Pesarattu with ginger chutney.', 320, 15, 45, 7),
  ('Pongal with sambar.', 350, 11, 58, 5),
  ('Adai with avial.', 380, 15, 50, 8),
  ('Ragi porridge with a handful of nuts.', 300, 8, 48, 6),
  ('Idiyappam with vegetable kurma.', 340, 8, 62, 5),
  ('Besan chilla with mint chutney.', 310, 14, 38, 6),
  ('Vegetable poha with peanuts.', 330, 8, 55, 5),
  ('Kambu (pearl millet) koozh with buttermilk.', 260, 6, 48, 5),
  ('Whole wheat dosa with sambar.', 320, 10, 54, 6),
  ('Sprouts salad with two idli.', 330, 14, 52, 9),
  ('Vegetable oats upma.', 320, 10, 50, 7),
  ('Paneer bhurji with two chapati.', 380, 18, 40, 5),
  ('Rava idli with sambar and a fruit.', 340, 9, 60, 5),
  ('Thinai (foxtail millet) pongal with chutney.', 330, 9, 56, 6),
  ('Curd rice with pomegranate and a fruit.', 320, 9, 55, 3),
  ('Appam with vegetable stew.', 360, 8, 60, 4),
  ('Moong dal dosa with chutney.', 310, 13, 44, 6),
  ('Ragi idli with sambar.', 300, 10, 52, 6),
  ('Vegetable semiya upma and an apple.', 330, 7, 60, 5),
  ('Boiled channa sundal with a banana.', 340, 13, 56, 9),
  ('Broken wheat (dalia) upma.', 310, 9, 54, 7),
  ('Vegetable paratha with a little oil and curd.', 380, 11, 55, 6),
  ('Oats idli with chutney and a fruit.', 320, 10, 54, 7),
  ('Black rice puttu with a banana.', 350, 7, 66, 4),
  ('Vegetable dosa with sambar.', 330, 9, 56, 6),
  ('Fruit bowl with curd and nuts.', 300, 10, 38, 6),
  ('Idli with milagai podi and sambar.', 340, 10, 60, 5),
];

/// 31 different lunches, one for each date of the month (1st first).
const monthLunch = <MonthMeal>[
  ('Rice, dal, keerai poriyal, a bowl of salad, buttermilk.', 520, 18, 85, 9),
  ('Brown rice, sambar, beans poriyal, curd.', 500, 17, 82, 9),
  ('Rice, rasam, drumstick kootu, salad.', 480, 14, 85, 8),
  ('Millet rice, dal curry, spinach poriyal.', 520, 25, 70, 8),
  ('Rice, dal, carrot beans poriyal, brinjal curry, curd.', 520, 17, 84, 10),
  ('Rice, sambar, cabbage poriyal, rasam, curd.', 540, 18, 82, 8),
  ('Rice, dal, vegetable curry, salad, buttermilk.', 560, 20, 82, 8),
  ('Two chapati, dal tadka, cucumber salad.', 480, 18, 70, 9),
  ('Small vegetable biryani with raita.', 560, 14, 86, 6),
  ('Lemon rice with a sprouts salad.', 490, 13, 82, 7),
  ('Rice, kuzhambu, beetroot poriyal, curd.', 510, 13, 86, 8),
  ('Ragi mudde with sambar and greens.', 480, 15, 82, 11),
  ('Rice, moong dal, ladies finger curry, salad.', 500, 17, 82, 9),
  ('Curd rice, vegetable poriyal and a fruit.', 470, 12, 80, 6),
  ('Varagu millet rice, dal, avial.', 510, 15, 82, 10),
  ('Rice, sambar, cabbage poriyal.', 540, 24, 80, 6),
  ('Rajma rice with a salad.', 540, 20, 88, 12),
  ('Two chapati, paneer curry, salad.', 540, 22, 62, 7),
  ('Rice, sambar, snake gourd poriyal, curd.', 490, 16, 82, 9),
  ('Vegetable pulao with raita.', 520, 13, 84, 6),
  ('Rice, dal, palak kootu, salad.', 500, 18, 82, 10),
  ('Thinai rice, mixed vegetable sambar, poriyal.', 500, 15, 84, 10),
  ('Rice, channa masala, salad.', 560, 22, 80, 9),
  ('Two chapati, mixed dal, vegetable poriyal.', 490, 18, 72, 10),
  ('Rice, rasam, chow chow kootu, curd.', 480, 13, 84, 7),
  ('Millet and vegetable bowl with dal.', 480, 18, 70, 10),
  ('Rice, vegetable sambar, pumpkin poriyal, buttermilk.', 500, 15, 86, 8),
  ('Rice, dal curry, beans poriyal, curd.', 540, 20, 82, 7),
  ('Kambu rice, dal, keerai masiyal.', 490, 16, 80, 10),
  ('Rice, vegetable kurma, cucumber raita.', 520, 13, 84, 7),
  ('Rice, dal, vegetable curry, salad, curd.', 530, 18, 84, 9),
];

/// 31 different dinners, one for each date of the month (1st first). Light and
/// early.
const monthDinner = <MonthMeal>[
  ('Vegetable soup and two chapati with a vegetable curry.', 430, 13, 65, 8),
  ('Two dosa with chutney and sprouts.', 420, 15, 58, 5),
  ('Light pongal with sambar.', 380, 11, 58, 5),
  ('Two chapati with kurma and a sundal.', 450, 15, 62, 9),
  ('Vegetable soup and a sprouts salad.', 280, 14, 38, 9),
  ('Three idli with a light dal.', 400, 14, 66, 7),
  ('Light khichdi with curd.', 380, 13, 58, 5),
  ('Ragi dosa with chutney.', 330, 8, 52, 6),
  ('Clear vegetable soup and one chapati.', 300, 10, 45, 7),
  ('Moong dal khichdi.', 360, 14, 56, 7),
  ('Two phulka with lauki curry.', 340, 10, 54, 7),
  ('Oats upma with vegetables.', 330, 10, 50, 7),
  ('Idiyappam with vegetable kurma.', 360, 8, 64, 5),
  ('Vegetable dalia.', 340, 10, 56, 8),
  ('Two chapati with mixed dal.', 380, 15, 58, 8),
  ('Tomato soup and a sprouts chaat.', 290, 12, 40, 8),
  ('A small bowl of curd rice.', 340, 9, 55, 3),
  ('Adai with chutney.', 380, 15, 50, 8),
  ('Two phulka with palak dal.', 360, 15, 52, 9),
  ('Vegetable stew with two appam.', 380, 8, 60, 4),
  ('Millet khichdi with curd.', 370, 12, 58, 6),
  ('Besan chilla with a salad.', 320, 14, 38, 6),
  ('Rasam rice with a vegetable poriyal.', 340, 9, 58, 5),
  ('Two chapati with cabbage curry.', 340, 10, 56, 7),
  ('Vegetable upma.', 320, 8, 52, 5),
  ('Paneer salad bowl.', 330, 20, 20, 6),
  ('Moong dal soup and one chapati.', 300, 15, 40, 7),
  ('Pesarattu with chutney.', 330, 14, 44, 7),
  ('Two idli with sambar.', 280, 9, 50, 5),
  ('Vegetable and dal soup with two multigrain toast.', 310, 13, 46, 7),
  ('Light khichdi with curd.', 380, 13, 58, 5),
];

/// The meals for a date: breakfast, lunch and dinner. They
/// change every day of the month.
List<MonthMeal> mealsForDate(DateTime d) {
  // The day of the year picks each meal with a different step. 31 is prime,
  // so no meal repeats within 31 days, and breakfast, lunch and dinner line up
  // differently every day instead of always as the same set.
  final doy = d.difference(DateTime(d.year)).inDays;
  return [
    monthBreakfast[doy % monthBreakfast.length],
    monthLunch[(doy * 7 + 3) % monthLunch.length],
    monthDinner[(doy * 11 + 5) % monthDinner.length],
  ];
}

/// Short health messages that motivate. One is shown on the Health page each
/// day, and the water reminders carry them too.
const motivationLines = <String>[
  'Your body listens to every meal. Feed it well today.',
  'Small healthy choices, repeated every day, build a strong life.',
  'A glass of water now is a gift to your body.',
  'You do not need to be perfect. Just follow today\'s plan.',
  'Eat slowly, breathe slowly, live well.',
  'Health is the real wealth. Take care of it today.',
  'Every healthy meal is a step towards a calm mind.',
  'Be kind to your body. It carries you everywhere.',
  'Today\'s good habit is tomorrow\'s strength.',
  'A fresh fruit today keeps the tiredness away.',
  'Calm mind, light food, strong body.',
  'Drink water, take a deep breath, smile.',
  'You are doing better than you think. Keep going.',
  'Healthy food is not a punishment. It is a way to love yourself.',
  'Sip water through the day and feel the energy come back.',
  'Start where you are. Use what you have. Do what you can.',
  'Peace of mind starts with a healthy body.',
  'One more glass of water, one more step to feeling good.',
  'Choose food that gives you energy, not just taste.',
  'Rest, hydrate, nourish. Your body will thank you.',
];

/// The message for a date; it changes every day.
String motivationFor(DateTime d) {
  final doy = d.difference(DateTime(d.year)).inDays;
  return motivationLines[doy % motivationLines.length];
}
