import '../../../../core/constants/surah_data_provider.dart';

class StreakRecoveryPower {
  final int availableShields;
  final int availableDiamonds;
  final int availableGold;
  final int totalAffordableDays;
  final int totalUnrepairedDays;

  const StreakRecoveryPower({
    required this.availableShields,
    required this.availableDiamonds,
    required this.availableGold,
    required this.totalAffordableDays,
    required this.totalUnrepairedDays,
  });

  bool get canAffordAll =>
      totalAffordableDays >= totalUnrepairedDays && totalUnrepairedDays > 0;
  bool get canAffordSome => totalAffordableDays > 0;
}

class SurahCompletionResult {
  final SureItem surah;
  final int xpGained;
  final int currentStreak;
  final int readCount;
  final bool isStreakSurah;
  final bool isBadgeUnlocked;
  final String? unlockedBadgeName;

  const SurahCompletionResult({
    required this.surah,
    this.xpGained = 50,
    this.currentStreak = 1,
    this.readCount = 1,
    this.isStreakSurah = false,
    this.isBadgeUnlocked = false,
    this.unlockedBadgeName,
  });
}

class SurahStreaksData {
  final int waqiahStreak;
  final int mulkStreak;
  final int nabaStreak;
  final int yasinStreak;
  final int fetihStreak;
  final int rahmanStreak;
  final int kehfStreak;
  final int sleepStreak;

  final int waqiahReadCount;
  final int mulkReadCount;
  final int nabaReadCount;
  final int yasinReadCount;
  final int fetihReadCount;
  final int rahmanReadCount;
  final int kehfReadCount;
  final int sleepReadCount;

  const SurahStreaksData({
    this.waqiahStreak = 0,
    this.mulkStreak = 0,
    this.nabaStreak = 0,
    this.yasinStreak = 0,
    this.fetihStreak = 0,
    this.rahmanStreak = 0,
    this.kehfStreak = 0,
    this.sleepStreak = 0,
    this.waqiahReadCount = 0,
    this.mulkReadCount = 0,
    this.nabaReadCount = 0,
    this.yasinReadCount = 0,
    this.fetihReadCount = 0,
    this.rahmanReadCount = 0,
    this.kehfReadCount = 0,
    this.sleepReadCount = 0,
  });
}

/// OCP lookup spec for tracked surah streak badges.
class SurahStreakSpec {
  final int? surahId;
  final String baseKey;
  final String effectiveStreakKey;
  final String targetBadgeId;
  final String badgeTitle;

  const SurahStreakSpec({
    required this.surahId,
    required this.baseKey,
    required this.effectiveStreakKey,
    required this.targetBadgeId,
    required this.badgeTitle,
  });

  static const List<SurahStreakSpec> specs = [
    SurahStreakSpec(
      surahId: 56,
      baseKey: 'Waqiah',
      effectiveStreakKey: 'Streak_Waqiah',
      targetBadgeId: 'waqiah_40',
      badgeTitle: 'Vakıa Muhafızı',
    ),
    SurahStreakSpec(
      surahId: 67,
      baseKey: 'Mulk',
      effectiveStreakKey: 'Streak_Mulk',
      targetBadgeId: 'mulk_40',
      badgeTitle: 'Mülk Muhafızı',
    ),
    SurahStreakSpec(
      surahId: 78,
      baseKey: 'Naba',
      effectiveStreakKey: 'Streak_Naba',
      targetBadgeId: 'naba_40',
      badgeTitle: 'Nebe Muhafızı',
    ),
    SurahStreakSpec(
      surahId: 36,
      baseKey: 'Yasin',
      effectiveStreakKey: 'Streak_Yasin',
      targetBadgeId: 'yasin_40',
      badgeTitle: 'Yâsîn Muhafızı',
    ),
    SurahStreakSpec(
      surahId: 48,
      baseKey: 'Fetih',
      effectiveStreakKey: 'Streak_Fetih',
      targetBadgeId: 'fetih_40',
      badgeTitle: 'Fetih Muhafızı',
    ),
    SurahStreakSpec(
      surahId: 55,
      baseKey: 'Rahman',
      effectiveStreakKey: 'Streak_Rahman',
      targetBadgeId: 'rahman_40',
      badgeTitle: 'Rahmân Muhafızı',
    ),
    SurahStreakSpec(
      surahId: 18,
      baseKey: 'Kehf',
      effectiveStreakKey: 'Streak_Kehf',
      targetBadgeId: 'kehf_40',
      badgeTitle: 'Kehf Muhafızı',
    ),
  ];

  static const SurahStreakSpec sleepSpec = SurahStreakSpec(
    surahId: null,
    baseKey: 'Sleep',
    effectiveStreakKey: 'Streak_Sleep',
    targetBadgeId: 'sleep_protection',
    badgeTitle: 'Gece Sığınağı',
  );

  static SurahStreakSpec? resolve(int surahId, String? streakKey) {
    for (final s in specs) {
      if (surahId == s.surahId ||
          streakKey == s.effectiveStreakKey ||
          streakKey == s.baseKey.toLowerCase()) {
        return s;
      }
    }
    if (surahId >= 112 ||
        streakKey == 'Streak_Sleep' ||
        streakKey == 'sleep') {
      return sleepSpec;
    }
    return null;
  }
}

class BadgeCatalogItem {
  final String id;
  final String title;
  final String description;
  final String icon;
  final int requiredXp;

  const BadgeCatalogItem({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.requiredXp,
  });
}

const List<BadgeCatalogItem> allBadgesCatalog = [
  BadgeCatalogItem(
    id: 'first_zikir',
    title: 'İlk Adım',
    description: 'İlk zikrinizi başarıyla çektiniz.',
    icon: '🌱',
    requiredXp: 10,
  ),
  BadgeCatalogItem(
    id: 'streak_3',
    title: '3 Gün İstikrar',
    description: '3 gün boyunca aralıksız zikir çekildi.',
    icon: '🔥',
    requiredXp: 50,
  ),
  BadgeCatalogItem(
    id: 'streak_7',
    title: 'Haftalık Muhafız',
    description: '7 günlük kesintisiz ibadet serisi.',
    icon: '🛡️',
    requiredXp: 150,
  ),
  BadgeCatalogItem(
    id: 'streak_30',
    title: 'Aylık Sadakat',
    description: '30 günlük istikrarlı zikir ve vird.',
    icon: '👑',
    requiredXp: 500,
  ),
  BadgeCatalogItem(
    id: 'zikir_1000',
    title: '1.000 Zikir',
    description: 'Toplamda 1.000 adet zikir tamamlandı.',
    icon: '📿',
    requiredXp: 200,
  ),
  BadgeCatalogItem(
    id: 'zikir_10000',
    title: '10.000 Zikir',
    description: 'Toplamda 10.000 adet zikir ve salavat.',
    icon: '💎',
    requiredXp: 1000,
  ),
];
