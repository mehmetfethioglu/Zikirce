class StreakRewardItem {
  final int day;
  final int coinReward;
  final int seedReward;
  final int hintReward;
  final bool hasShieldReward;
  final bool isSpecialChest;
  final String title;

  const StreakRewardItem({
    required this.day,
    required this.coinReward,
    required this.seedReward,
    this.hintReward = 0,
    this.hasShieldReward = false,
    this.isSpecialChest = false,
    required this.title,
  });

  static const List<StreakRewardItem> standardCycle = [
    StreakRewardItem(
      day: 1,
      coinReward: 50,
      seedReward: 10,
      title: 'Başlangıç Kıvılcımı',
    ),
    StreakRewardItem(
      day: 2,
      coinReward: 100,
      seedReward: 20,
      title: 'Kadim Yolcu',
    ),
    StreakRewardItem(
      day: 3,
      coinReward: 150,
      seedReward: 30,
      hintReward: 1,
      title: 'Bilgelik Adımı',
    ),
    StreakRewardItem(
      day: 4,
      coinReward: 200,
      seedReward: 40,
      title: 'Ateşli Kararlılık',
    ),
    StreakRewardItem(
      day: 5,
      coinReward: 250,
      seedReward: 50,
      hasShieldReward: true,
      title: 'Kalkan Kuşanma',
    ),
    StreakRewardItem(
      day: 6,
      coinReward: 300,
      seedReward: 60,
      title: 'Büyük Eşik',
    ),
    StreakRewardItem(
      day: 7,
      coinReward: 500,
      seedReward: 150,
      hintReward: 2,
      isSpecialChest: true,
      title: 'Büyük Kadim Sandık',
    ),
  ];
}

class DailyStreakState {
  final int currentStreak;
  final int maxStreak;
  final String? lastPlayedDate;
  final String? lastClaimedDate;
  final int streakFreezeCount;
  final bool isBroken;
  final int brokenStreakCount;
  final bool wasFreezeUsedToday;

  const DailyStreakState({
    this.currentStreak = 0,
    this.maxStreak = 0,
    this.lastPlayedDate,
    this.lastClaimedDate,
    this.streakFreezeCount = 1, // 1 free freeze shield on start
    this.isBroken = false,
    this.brokenStreakCount = 0,
    this.wasFreezeUsedToday = false,
  });

  int get dayInCycle {
    if (currentStreak <= 0) return 1;
    final mod = currentStreak % 7;
    return mod == 0 ? 7 : mod;
  }

  bool get isPlayedToday {
    if (lastPlayedDate == null) return false;
    final today = _formatDate(DateTime.now());
    return lastPlayedDate == today;
  }

  bool get isClaimedToday {
    if (lastClaimedDate == null) return false;
    final today = _formatDate(DateTime.now());
    return lastClaimedDate == today;
  }

  StreakRewardItem get todayReward {
    final day = dayInCycle;
    return StreakRewardItem.standardCycle.firstWhere(
      (r) => r.day == day,
      orElse: () => StreakRewardItem.standardCycle.first,
    );
  }

  static String _formatDate(DateTime dt) {
    return '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  DailyStreakState copyWith({
    int? currentStreak,
    int? maxStreak,
    String? lastPlayedDate,
    String? lastClaimedDate,
    int? streakFreezeCount,
    bool? isBroken,
    int? brokenStreakCount,
    bool? wasFreezeUsedToday,
  }) {
    return DailyStreakState(
      currentStreak: currentStreak ?? this.currentStreak,
      maxStreak: maxStreak ?? this.maxStreak,
      lastPlayedDate: lastPlayedDate ?? this.lastPlayedDate,
      lastClaimedDate: lastClaimedDate ?? this.lastClaimedDate,
      streakFreezeCount: streakFreezeCount ?? this.streakFreezeCount,
      isBroken: isBroken ?? this.isBroken,
      brokenStreakCount: brokenStreakCount ?? this.brokenStreakCount,
      wasFreezeUsedToday: wasFreezeUsedToday ?? this.wasFreezeUsedToday,
    );
  }
}
