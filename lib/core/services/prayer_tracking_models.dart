const List<String> kFardPrayers = [
  'Sabah',
  'Öğle',
  'İkindi',
  'Akşam',
  'Yatsı',
];

const Map<String, (String icon, String color)> kPrayerMeta = {
  'Sabah': ('🌙', '#C1D9F9'),
  'Öğle': ('☀️', '#F7D6A7'),
  'İkindi': ('🌤️', '#F3B29B'),
  'Akşam': ('🌆', '#D0C4DF'),
  'Yatsı': ('🌃', '#E1C5ED'),
};

class TodayPrayerStatusItem {
  final String prayerName;
  final bool isCompleted;
  final int kazaCount;
  final String icon;
  final String badgeColorHex;

  const TodayPrayerStatusItem({
    required this.prayerName,
    required this.isCompleted,
    required this.kazaCount,
    required this.icon,
    required this.badgeColorHex,
  });
}

class PastUnansweredDay {
  final String dateStr;
  final DateTime date;
  final String formattedDate;
  final List<String> unansweredPrayers;

  const PastUnansweredDay({
    required this.dateStr,
    required this.date,
    required this.formattedDate,
    required this.unansweredPrayers,
  });
}

class PastDaysCheckResult {
  final List<PastUnansweredDay> recentDays;
  final List<String> olderDates;

  const PastDaysCheckResult({
    required this.recentDays,
    required this.olderDates,
  });

  bool get hasAny => recentDays.isNotEmpty || olderDates.isNotEmpty;
  bool get hasRecent => recentDays.isNotEmpty;
  bool get hasOlder => olderDates.isNotEmpty;
}
