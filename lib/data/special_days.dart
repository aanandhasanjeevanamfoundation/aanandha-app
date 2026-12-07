import '../services/rewards_service.dart';

/// A day worth marking on the calendar.
class SpecialDay {
  const SpecialDay({
    required this.month,
    required this.day,
    required this.title,
    this.year,
    this.about = '',
  });

  /// A special day the foundation added on the server (one exact date).
  factory SpecialDay.fromJson(Map<String, dynamic> j) {
    final d = DateTime.parse(j['day'] as String);
    return SpecialDay(
      year: d.year,
      month: d.month,
      day: d.day,
      title: j['title'] as String? ?? '',
      about: j['about'] as String? ?? '',
    );
  }

  /// Null for a day that comes back every year on the same date.
  final int? year;
  final int month, day;
  final String title, about;

  bool isOn(DateTime d) =>
      d.month == month && d.day == day && (year == null || year == d.year);
}

/// Observances that fall on the same date every year.
const fixedSpecialDays = <SpecialDay>[
  SpecialDay(
    month: 1,
    day: 1,
    title: "New Year's Day",
    about: 'The first day of the year.',
  ),
  SpecialDay(
    month: 1,
    day: 12,
    title: 'National Youth Day',
    about: "Swami Vivekananda's birth anniversary.",
  ),
  SpecialDay(
    month: 1,
    day: 26,
    title: 'Republic Day',
    about: 'National holiday of India.',
  ),
  SpecialDay(
    month: 2,
    day: 4,
    title: 'World Cancer Day',
    about: 'Awareness and care for those with cancer.',
  ),
  SpecialDay(
    month: 2,
    day: 21,
    title: 'International Mother Language Day',
    about: 'Celebrating every mother tongue.',
  ),
  SpecialDay(
    month: 2,
    day: 28,
    title: 'National Science Day',
    about: 'A day to value science and curiosity.',
  ),
  SpecialDay(
    month: 3,
    day: 8,
    title: "International Women's Day",
    about: 'Honouring women everywhere.',
  ),
  SpecialDay(
    month: 3,
    day: 20,
    title: 'International Day of Happiness',
    about: 'A day to value happiness and wellbeing.',
  ),
  SpecialDay(
    month: 3,
    day: 22,
    title: 'World Water Day',
    about: 'Every drop of water counts.',
  ),
  SpecialDay(
    month: 4,
    day: 7,
    title: 'World Health Day',
    about: 'Health and wellbeing for everyone.',
  ),
  SpecialDay(
    month: 4,
    day: 14,
    title: 'Tamil New Year',
    about: 'Puthandu, the first day of the Tamil year.',
  ),
  SpecialDay(
    month: 4,
    day: 22,
    title: 'Earth Day',
    about: 'A day to care for our planet.',
  ),
  SpecialDay(
    month: 5,
    day: 1,
    title: 'Labour Day',
    about: 'Honouring the work of every worker.',
  ),
  SpecialDay(
    month: 5,
    day: 12,
    title: 'International Nurses Day',
    about: 'Thanks to those who care for us.',
  ),
  SpecialDay(
    month: 5,
    day: 31,
    title: 'World No Tobacco Day',
    about: 'A day for a healthy, tobacco free life.',
  ),
  SpecialDay(
    month: 6,
    day: 5,
    title: 'World Environment Day',
    about: 'A day to care for nature.',
  ),
  SpecialDay(
    month: 6,
    day: 14,
    title: 'World Blood Donor Day',
    about: 'Thank you to everyone who gives blood.',
  ),
  SpecialDay(
    month: 6,
    day: 21,
    title: 'International Yoga Day',
    about: 'The day the world celebrates yoga.',
  ),
  SpecialDay(
    month: 7,
    day: 1,
    title: "National Doctors' Day",
    about: 'Thanks to our doctors.',
  ),
  SpecialDay(
    month: 7,
    day: 11,
    title: 'World Population Day',
    about: 'Caring for people and the planet.',
  ),
  SpecialDay(
    month: 7,
    day: 18,
    title: 'Nelson Mandela International Day',
    about: 'A day of service to others.',
  ),
  SpecialDay(
    month: 8,
    day: 12,
    title: 'International Youth Day',
    about: 'A day for young people.',
  ),
  SpecialDay(
    month: 8,
    day: 15,
    title: 'Independence Day',
    about: 'National holiday of India.',
  ),
  SpecialDay(
    month: 8,
    day: 29,
    title: 'National Sports Day',
    about: 'A day for movement and sport.',
  ),
  SpecialDay(
    month: 9,
    day: 5,
    title: "Teachers' Day",
    about: 'Thanks to every teacher and guide.',
  ),
  SpecialDay(
    month: 9,
    day: 10,
    title: 'World Suicide Prevention Day',
    about: 'Listening and caring for each other.',
  ),
  SpecialDay(
    month: 9,
    day: 21,
    title: 'International Day of Peace',
    about: 'A day for peace in the world and in the mind.',
  ),
  SpecialDay(
    month: 10,
    day: 1,
    title: 'International Day of Older Persons',
    about: 'Respect for our elders.',
  ),
  SpecialDay(
    month: 10,
    day: 2,
    title: 'Gandhi Jayanti',
    about: 'Birth anniversary of Mahatma Gandhi.',
  ),
  SpecialDay(
    month: 10,
    day: 10,
    title: 'World Mental Health Day',
    about: 'Care for the mind.',
  ),
  SpecialDay(
    month: 10,
    day: 16,
    title: 'World Food Day',
    about: 'Healthy food for everyone.',
  ),
  SpecialDay(
    month: 11,
    day: 14,
    title: "Children's Day",
    about: 'Birth anniversary of Pandit Nehru.',
  ),
  SpecialDay(
    month: 11,
    day: 14,
    title: 'World Diabetes Day',
    about: 'Awareness for a healthy life.',
  ),
  SpecialDay(
    month: 11,
    day: 16,
    title: 'International Day for Tolerance',
    about: 'Respect for every person.',
  ),
  SpecialDay(
    month: 12,
    day: 3,
    title: 'International Day of Persons with Disabilities',
    about: 'Inclusion for everyone.',
  ),
  SpecialDay(
    month: 12,
    day: 10,
    title: 'Human Rights Day',
    about: 'Dignity for every person.',
  ),
  SpecialDay(
    month: 12,
    day: 21,
    title: 'World Meditation Day',
    about: 'A day to meditate together.',
  ),
  SpecialDay(
    month: 12,
    day: 25,
    title: 'Christmas Day',
    about: 'A day of love and sharing.',
  ),
];

/// Special days the foundation added on the server (see as_backend
/// manage-days.js). Filled by [RemoteData].
final serverSpecialDays = <SpecialDay>[];

/// Every special day on [d]: the yearly ones and the ones from the server.
List<SpecialDay> specialDaysOn(DateTime d) => [
  for (final s in [...serverSpecialDays, ...fixedSpecialDays])
    if (s.isOn(d)) s,
];

/// All special days in a month, in date order.
List<(DateTime, SpecialDay)> specialDaysInMonth(int year, int month) {
  final last = DateTime(year, month + 1, 0).day;
  return [
    for (var day = 1; day <= last; day++)
      for (final s in specialDaysOn(DateTime(year, month, day)))
        (DateTime(year, month, day), s),
  ];
}

/// The meditation days on [d]: the ones the foundation added on the server
/// (special meditations, with their own name), or else the daily live class
/// (Monday to Saturday, 5:00 AM to 6:00 AM on Zoom). Sundays have none.
List<SpecialDay> meditationDaysOn(DateTime d) {
  final added = [
    for (final s in serverSpecialDays)
      if (s.isOn(d)) s,
  ];
  if (added.isNotEmpty) return added;
  if (AppRewards.isClassDay(d)) {
    return [
      SpecialDay(
        year: d.year,
        month: d.month,
        day: d.day,
        title: 'Relax & Reconnect',
        about: 'Daily live meditation  |  5:00 AM - 6:00 AM on Zoom',
      ),
    ];
  }
  return const [];
}

/// True when there is a meditation on [d].
bool isMeditationDay(DateTime d) => meditationDaysOn(d).isNotEmpty;

/// True when the foundation added a special meditation on [d] (not the daily
/// class).
bool isSpecialMeditation(DateTime d) => serverSpecialDays.any((s) => s.isOn(d));

/// True when [text] is about yoga or meditation.
bool isYogaOrMeditationText(String text) {
  final t = text.toLowerCase();
  return t.contains('yoga') || t.contains('meditation');
}

/// The yearly observances on [d] that are about yoga or meditation
/// (International Yoga Day, World Meditation Day, ...).
List<SpecialDay> yogaMeditationDaysOn(DateTime d) => [
  for (final s in fixedSpecialDays)
    if (s.isOn(d) && isYogaOrMeditationText(s.title)) s,
];
