import '../theme/app_theme.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';

import '../config/payment_config.dart';

class Article {
  const Article({
    required this.title,
    required this.summary,
    required this.category,
    required this.date,
    required this.readMin,
    required this.body,
    required this.colors,
    required this.icon,
    this.image,
  });

  final String title, summary, category, date, body;

  /// Photo: a web link or an asset path. Null shows the painted scene.
  final String? image;
  final int readMin;
  final List<Color> colors;
  final IconData icon;
}

class EventItem {
  const EventItem({
    required this.date,
    required this.title,
    required this.subtitle,
    required this.time,
  });

  /// An event the admin added on the server (one exact date).
  factory EventItem.fromJson(Map<String, dynamic> j) {
    final d = DateTime.parse(j['day'] as String);
    return EventItem(
      date: DateTime(d.year, d.month, d.day),
      title: j['title'] as String? ?? '',
      subtitle: j['subtitle'] as String? ?? '',
      time: j['time'] as String? ?? '',
    );
  }

  final DateTime date;
  final String title, subtitle, time;
}

class SessionItem {
  const SessionItem({
    required this.title,
    required this.date,
    required this.time,
    required this.upcoming,
    this.icon = LucideIcons.video,
  });

  final String title, date, time;
  final bool upcoming;
  final IconData icon;
}

class ShortItem {
  const ShortItem({
    required this.title,
    required this.duration,
    required this.colors,
  });

  final String title, duration;
  final List<Color> colors;
}

final shorts = <ShortItem>[
  ShortItem(
    title: '1 Minute Deep Breathing',
    duration: '0:58',
    colors: [Color(0xFFF2B35E), AppColors.tint(const Color(0xFF05600F))],
  ),
  ShortItem(
    title: 'Quick Stress Relief',
    duration: '0:45',
    colors: [AppColors.tint(const Color(0xFFB7D88B)), AppColors.tint(const Color(0xFF2E7D5B))],
  ),
  ShortItem(
    title: 'Mindful Moment',
    duration: '0:52',
    colors: [AppColors.fill(const Color(0xFFD9C8A8)), AppColors.tint(const Color(0xFF5A6B5E))],
  ),
  ShortItem(
    title: 'Affirmations for Peace',
    duration: '0:40',
    colors: [Color(0xFF8A6B4A), Color(0xFF2B2A1F)],
  ),
  ShortItem(
    title: 'Morning Energy Boost',
    duration: '0:59',
    colors: [Color(0xFFF6A25C), Color(0xFF6B3E3E)],
  ),
];

class ProgramItem {
  const ProgramItem({
    required this.title,
    required this.weeks,
    required this.level,
    required this.about,
    required this.colors,
    required this.icon,
    this.price = programPriceRupees,
    this.image,
  });

  /// The server sends the text; the colors and icon are picked locally.
  factory ProgramItem.fromJson(Map<String, dynamic> json, int index) {
    final looks = <(List<Color>, IconData)>[
      ([AppColors.fill(const Color(0xFFF3A6C4)), AppColors.tint(const Color(0xFF2E7D5B))], LucideIcons.flower2),
      ([AppColors.fill(const Color(0xFFD9C8A8)), AppColors.tint(const Color(0xFF5A6B5E))], LucideIcons.wind),
      ([Color(0xFFF6A25C), AppColors.tint(const Color(0xFF05600F))], LucideIcons.brain),
      ([Color(0xFF7FB6D6), Color(0xFF2E5C6B)], LucideIcons.moon),
    ];
    final look = looks[index % looks.length];
    return ProgramItem(
      title: json['title'] as String,
      weeks: (json['weeks'] as num).toInt(),
      level: json['level'] as String,
      about: json['about'] as String? ?? '',
      colors: look.$1,
      icon: look.$2,
      price: (json['price'] as num?)?.toInt() ?? programPriceRupees,
      image: _mudraFor(index),
    );
  }

  final String title, level, about;
  final int weeks;

  /// Fee in rupees.
  final int price;

  /// Photo: a web link or an asset path. Null shows the colour gradient.
  final String? image;
  final List<Color> colors;
  final IconData icon;
}

/// Mudra picture for a program that comes from the server without a photo.
String _mudraFor(int index) {
  const files = [7, 9, 8, 12, 11, 10, 6, 1, 2, 4];
  return 'assets/images/mudra/mudra_${files[index % files.length]}.webp';
}

const programLevels = ['All', 'Beginner', 'All Levels', 'Advanced'];

/// Sample data, replaced by the backend's list when the server is reachable.
final programs = <ProgramItem>[
  ProgramItem(
    title: 'Mindful Living Program',
    image: 'assets/images/mudra/mudra_7.webp',
    weeks: 4,
    level: 'Beginner',
    about: 'Build daily habits of awareness, gratitude and calm.',
    colors: [AppColors.fill(const Color(0xFFF3A6C4)), AppColors.tint(const Color(0xFF2E7D5B))],
    icon: LucideIcons.flower2,
  ),
  ProgramItem(
    title: 'Stress Relief Program',
    image: 'assets/images/mudra/mudra_9.webp',
    weeks: 4,
    level: 'All Levels',
    about: 'Simple breathing and relaxation tools for a lighter mind.',
    colors: [AppColors.fill(const Color(0xFFD9C8A8)), AppColors.tint(const Color(0xFF5A6B5E))],
    icon: LucideIcons.wind,
  ),
  ProgramItem(
    title: 'Inner Transformation',
    image: 'assets/images/mudra/mudra_8.webp',
    weeks: 8,
    level: 'Advanced',
    about: 'A deep practice of meditation, self-inquiry and service.',
    colors: [Color(0xFFF6A25C), AppColors.tint(const Color(0xFF05600F))],
    icon: LucideIcons.brain,
  ),
  ProgramItem(
    title: 'Better Sleep Yoga',
    image: 'assets/images/mudra/mudra_12.webp',
    weeks: 3,
    level: 'Beginner',
    about: 'Gentle evening yoga to calm the body before sleep.',
    colors: [Color(0xFF7FB6D6), Color(0xFF2E5C6B)],
    icon: LucideIcons.moon,
  ),
];

/// A community group. Every post belongs to one group.
class CommunityGroup {
  const CommunityGroup({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    this.posts = 0,
  });

  factory CommunityGroup.fromJson(Map<String, dynamic> json) => CommunityGroup(
    id: (json['id'] as num).toInt(),
    name: json['name'] as String,
    description: json['description'] as String? ?? '',
    icon: groupIcon(json['icon'] as String?),
    posts: (json['posts'] as num?)?.toInt() ?? 0,
  );

  final int id;
  final String name, description;
  final IconData icon;
  final int posts;
}

/// Icon for the name the server sends in the group's icon column.
IconData groupIcon(String? name) => switch (name) {
  'meditation' => LucideIcons.brain,
  'yoga' => LucideIcons.accessibility,
  'health' => LucideIcons.heart,
  'spiritual' => LucideIcons.flower2,
  _ => LucideIcons.users,
};

class CommunityPost {
  CommunityPost({
    required this.name,
    required this.ago,
    required this.text,
    this.likes = 0,
    this.id,
    this.groupId,
    this.groupName = '',
  });

  factory CommunityPost.fromJson(Map<String, dynamic> json) => CommunityPost(
    id: (json['id'] as num?)?.toInt(),
    name: json['name'] as String,
    ago: json['ago'] as String? ?? '',
    text: json['text'] as String,
    likes: (json['likes'] as num?)?.toInt() ?? 0,
    groupId: (json['groupId'] as num?)?.toInt(),
    groupName: json['groupName'] as String? ?? '',
  );

  final int? id;
  final int? groupId;
  final String name, ago, text, groupName;
  int likes;
  bool liked = false;
}

/// Sample groups, replaced by the server's list when it is reachable.
final communityGroups = <CommunityGroup>[
  CommunityGroup(
    id: 1,
    name: 'Meditation Circle',
    description: 'Share your daily meditation and silence practice.',
    icon: groupIcon('meditation'),
  ),
  CommunityGroup(
    id: 2,
    name: 'Yoga & Fitness',
    description: 'Asanas, breathing and keeping the body active.',
    icon: groupIcon('yoga'),
  ),
  CommunityGroup(
    id: 3,
    name: 'Healthy Living',
    description: 'Food, sleep and everyday habits for a healthy life.',
    icon: groupIcon('health'),
  ),
  CommunityGroup(
    id: 4,
    name: 'Spiritual Growth',
    description: 'Questions, insights and stories from the inner journey.',
    icon: groupIcon('spiritual'),
  ),
];

/// Newest first. New posts from the member are added to the front.
final communityPosts = <CommunityPost>[
  CommunityPost(
    name: 'Lakshmi',
    ago: '2 hours ago',
    text: "Today's meditation helped me feel calmer. Grateful!",
    likes: 12,
    groupId: 1,
    groupName: 'Meditation Circle',
  ),
  CommunityPost(
    name: 'Arun',
    ago: '5 hours ago',
    text: 'The breathing technique really helped my sleep. Thank you!',
    likes: 8,
    groupId: 1,
    groupName: 'Meditation Circle',
  ),
  CommunityPost(
    name: 'Meera',
    ago: '1 day ago',
    text: 'Completed my 7-day meditation streak! Feeling more positive.',
    likes: 21,
    groupId: 1,
    groupName: 'Meditation Circle',
  ),
];

const articleCategories = ['All', 'Health', 'Mind', 'Spiritual', 'Life'];

final articles = <Article>[
  Article(
    title: 'Incredible India: A Land of Timeless Wisdom',
    image: 'assets/images/articles/art_1.webp',
    summary:
        'From the Himalayas to the southern seas, wisdom lives everywhere.',
    category: 'Life',
    date: '2 Nov 2026',
    readMin: 6,
    colors: [Color(0xFFF2B35E), AppColors.tint(const Color(0xFF2E7D5B))],
    icon: LucideIcons.landmark,
    body:
        'India is a land where every mountain, river and temple carries a '
        'story of yoga, devotion and inner peace. For thousands of years, '
        'seekers have walked these paths in search of stillness.\n\nThe same '
        'wisdom is available to us today. A few quiet minutes of breathing, '
        'gratitude and mindful living connect us to this timeless heritage.',
  ),
  Article(
    title: 'The Art of Deep Rest and Restful Sleep',
    image: 'assets/images/articles/art_2.webp',
    summary: 'True rest heals the body and calms the restless mind.',
    category: 'Mind',
    date: '1 Nov 2026',
    readMin: 5,
    colors: [Color(0xFF7FB6D6), AppColors.tint(const Color(0xFF2E7D5B))],
    icon: LucideIcons.moon,
    body:
        'Like the sun that sets and the moon that rises, the body needs its '
        'own rhythm of rest. Deep rest is not laziness, it is the foundation '
        'of health.\n\nSwitch off screens an hour before bed, lie down '
        'comfortably and relax every part of the body from toe to head. Let '
        'the breath become slow and soft.',
  ),
  Article(
    title: 'Bhajan and Kirtan: Music That Heals the Heart',
    image: 'assets/images/articles/art_3.webp',
    summary: 'Devotional music brings joy, unity and a peaceful mind.',
    category: 'Spiritual',
    date: '30 Oct 2026',
    readMin: 5,
    colors: [AppColors.fill(const Color(0xFFD9B8E8)), Color(0xFF2E5C6B)],
    icon: LucideIcons.music,
    body:
        'When voices, drums and cymbals join in devotion, the mind forgets '
        'its worries. Kirtan has been a path of joy and surrender for '
        'generations.\n\nYou do not need to be a singer. Simply listen, '
        'clap or hum along, and feel the heart open.',
  ),
  Article(
    title: 'Self-Care Rituals for Body and Soul',
    image: 'assets/images/articles/art_4.webp',
    summary: 'Caring for yourself is the first step to caring for others.',
    category: 'Health',
    date: '28 Oct 2026',
    readMin: 4,
    colors: [AppColors.tint(const Color(0xFFB7D88B)), AppColors.tint(const Color(0xFF2F4A34))],
    icon: LucideIcons.flower2,
    body:
        'Ancient traditions treated bathing, oiling and grooming as sacred '
        'acts of self-care, often shared with friends and family by the '
        'water.\n\nMake time each week for a warm bath, a gentle massage or a '
        'quiet walk. Small rituals refresh the body and lift the spirit.',
  ),
];

final events = <EventItem>[
  EventItem(
    date: DateTime(2026, 10, 14),
    title: 'Morning Pranayama',
    subtitle: 'Breathing Practice',
    time: '6:00 AM - 7:00 AM',
  ),
  EventItem(
    date: DateTime(2026, 10, 15),
    title: 'Mindful Eating Workshop',
    subtitle: 'Wellness Program',
    time: '5:00 PM - 6:30 PM',
  ),
  EventItem(
    date: DateTime(2026, 10, 16),
    title: 'World Food Day',
    subtitle: 'Awareness Program',
    time: '10:00 AM - 12:00 PM',
  ),
  EventItem(
    date: DateTime(2026, 10, 16),
    title: 'Yoga & Meditation',
    subtitle: 'Guided Session',
    time: '7:00 PM - 8:00 PM',
  ),
  EventItem(
    date: DateTime(2026, 10, 17),
    title: 'Sath Sangam - Trichy',
    subtitle: 'Direct Session',
    time: '10:30 AM - 2:00 PM',
  ),
  EventItem(
    date: DateTime(2026, 10, 18),
    title: 'Sunday Satsang',
    subtitle: 'Community Gathering',
    time: '6:00 AM - 7:30 AM',
  ),
  EventItem(
    date: DateTime(2026, 10, 25),
    title: 'Sunday Satsang',
    subtitle: 'Community Gathering',
    time: '6:00 AM - 7:30 AM',
  ),
  EventItem(
    date: DateTime(2026, 10, 28),
    title: 'Stress Relief Workshop',
    subtitle: 'Wellness Program',
    time: '5:30 PM - 7:00 PM',
  ),
  EventItem(
    date: DateTime(2026, 11, 1),
    title: 'Sunday Satsang',
    subtitle: 'Community Gathering',
    time: '6:00 AM - 7:30 AM',
  ),
  EventItem(
    date: DateTime(2026, 11, 7),
    title: 'Yoga & Meditation',
    subtitle: 'Guided Session',
    time: '7:00 PM - 8:00 PM',
  ),
  EventItem(
    date: DateTime(2026, 11, 14),
    title: 'Mindfulness Day Retreat',
    subtitle: 'Direct Session',
    time: '9:00 AM - 4:00 PM',
  ),
];

const liveSessions = <SessionItem>[
  SessionItem(
    title: 'Meditation for Inner Peace',
    date: '20 Oct 2026',
    time: '6:00 AM - 7:00 AM',
    upcoming: true,
    icon: LucideIcons.brain,
  ),
  SessionItem(
    title: 'Evening Yoga Flow',
    date: '9 Oct 2026',
    time: '6:00 PM - 7:00 PM',
    upcoming: false,
  ),
  SessionItem(
    title: 'Stress Release Meditation',
    date: '2 Oct 2026',
    time: '7:00 AM - 8:00 AM',
    upcoming: false,
    icon: LucideIcons.brain,
  ),
];
