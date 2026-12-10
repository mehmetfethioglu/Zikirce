import 'package:flutter/material.dart' hide Badge;
import '../models/badge_models.dart';
import '../models/user_rank.dart';

/// Static badge catalog builder for all badge categories.
abstract final class BadgeCatalog {
  static List<Badge> createInitialBadges() {
    return <Badge>[
      ...createZikirRankBadges(),
      ...createKuranPageBadges(),
      ..._createMajorSurahGuardianBadges(),
      ..._createAdditionalSurahGuardianBadges(),
      ...createHatimBadges(),
      ...createIrfanBadges(),
      ...createHafizlikBadges(),
    ];
  }

  static List<Badge> createZikirRankBadges() {
    return UserRank.getAllRanks()
        .map(
          (rank) => Badge(
            id: 'rank_${rank.level.value}',
            category: 'Zikir',
            name: rank.name,
            description: rank.description,
            iconPath: rank.birdAnimationFile,
            emoji: rank.badge,
            glowColor: rank.glowColor,
            criteria: rank.criteriaDisplay,
            unlockCost: rank.unlockCost,
          ),
        )
        .toList();
  }

  static List<Badge> createKuranPageBadges() {
    return <Badge>[
      Badge(
        id: 'quran_first_step',
        category: 'Kuran',
        name: 'Nurlu Başlangıç',
        description: 'Kuran\'dan ilk sayfanızı başarıyla okuyun.',
        iconPath: 'assets/images/badge_quran_first.png',
        emoji: '📖',
        glowColor: const Color(0xFF4CAF50),
        criteria: 'İlk Kuran Sayfası',
      ),
      Badge(
        id: 'quran_10_pages',
        category: 'Kuran',
        name: 'Kuran Dostu',
        description: 'Toplamda 10 sayfa Kuran okuyarak bu mertebeye ulaşın.',
        iconPath: 'assets/images/badge_quran_10.png',
        emoji: '📜',
        glowColor: const Color(0xFF03A9F4),
        criteria: '10 Sayfa Oku',
      ),
      Badge(
        id: 'quran_100_pages',
        category: 'Kuran',
        name: 'Kuran Okuyucusu',
        description: 'Toplamda 100 sayfa Kuran okuyarak nurunuzu artırın.',
        iconPath: 'assets/images/badge_quran_100.png',
        emoji: '📚',
        glowColor: const Color(0xFFE91E63),
        criteria: '100 Sayfa Oku',
      ),
    ];
  }

  static List<Badge> _createMajorSurahGuardianBadges() {
    return <Badge>[
      Badge(
        id: 'waqiah_40',
        category: 'Kuran',
        name: 'Vakıa Muhafızı',
        description: '40 defa Vâkıa Sûresi okuyarak rızık ve bereket kapılarına erişin.',
        iconPath: 'assets/images/badge_waqiah.png',
        emoji: '💎',
        glowColor: const Color(0xFF2E7D32),
        criteria: '40 Okuma Hedefi',
        targetReadCount: 40,
        targetDays: 40,
      ),
      Badge(
        id: 'mulk_40',
        category: 'Kuran',
        name: 'Mülk Muhafızı',
        description: '40 defa Mülk Sûresi okuyarak kabir nuruna ve manevi şefaate vesile olun.',
        iconPath: 'assets/images/badge_mulk.png',
        emoji: '🌙',
        glowColor: const Color(0xFF1565C0),
        criteria: '40 Okuma Hedefi',
        targetReadCount: 40,
        targetDays: 40,
      ),
      Badge(
        id: 'naba_40',
        category: 'Kuran',
        name: 'Nebe Muhafızı',
        description: '40 defa Nebe Sûresi okuyarak büyük müjdelere ve hakikate nail olun.',
        iconPath: 'assets/images/badge_naba.png',
        emoji: '☀️',
        glowColor: const Color(0xFFEF6C00),
        criteria: '40 Okuma Hedefi',
        targetReadCount: 40,
        targetDays: 40,
      ),
      Badge(
        id: 'yasin_40',
        category: 'Kuran',
        name: 'Yâsîn Muhafızı',
        description: '40 defa Yâsîn-i Şerîf okuyarak kalplerin nuruna ve hacetlerin kabulüne erişin.',
        iconPath: 'assets/images/badge_quran_first.png',
        emoji: '💚',
        glowColor: const Color(0xFF00897B),
        criteria: '40 Okuma Hedefi',
        targetReadCount: 40,
        targetDays: 40,
      ),
    ];
  }

  static List<Badge> _createAdditionalSurahGuardianBadges() {
    return <Badge>[
      Badge(
        id: 'fetih_40',
        category: 'Kuran',
        name: 'Fetih Muhafızı',
        description: '40 defa Fetih Sûresi okuyarak manevi zafer ve hayırlı kapıların açılmasına vesile olun.',
        iconPath: 'assets/images/badge_quran_10.png',
        emoji: '🗡️',
        glowColor: const Color(0xFFD81B60),
        criteria: '40 Okuma Hedefi',
        targetReadCount: 40,
        targetDays: 40,
      ),
      Badge(
        id: 'rahman_40',
        category: 'Kuran',
        name: 'Rahmân Muhafızı',
        description: '40 defa Rahmân Sûresi okuyarak sonsuz nimetlerin şükrüne nail olun.',
        iconPath: 'assets/images/badge_quran_100.png',
        emoji: '🌸',
        glowColor: const Color(0xFF8E24AA),
        criteria: '40 Okuma Hedefi',
        targetReadCount: 40,
        targetDays: 40,
      ),
      Badge(
        id: 'kehf_40',
        category: 'Kuran',
        name: 'Kehf Muhafızı',
        description: '40 defa Kehf Sûresi okuyarak Cuma günlerinin nuruna ve fitnelerden korunma kalkanına sığının.',
        iconPath: 'assets/images/badge_quran_first.png',
        emoji: '⛰️',
        glowColor: const Color(0xFF5D4037),
        criteria: '40 Okuma Hedefi',
        targetReadCount: 40,
        targetDays: 40,
      ),
      Badge(
        id: 'sleep_protection',
        category: 'Kuran',
        name: 'Gece Sığınağı',
        description: 'Her gün uyumadan önce Felak, Nâs ve İhlas sûrelerini okuyarak manevi koruma kalkanına sığının.',
        iconPath: 'assets/images/badge_sleep.png',
        emoji: '🛡️',
        glowColor: const Color(0xFF4A148C),
        criteria: '40 Günlük Vird',
        targetReadCount: 40,
        targetDays: 40,
      ),
    ];
  }

  static List<Badge> createHatimBadges() {
    return <Badge>[
      Badge(
        id: 'hatim_completed',
        category: 'Kuran',
        name: 'Hatim Tamamlayıcı',
        description: 'En az 1 hatmi tamamen bitirin.',
        iconPath: 'assets/images/badge_hatim.png',
        emoji: '🕌',
        glowColor: const Color(0xFF9C27B0),
        criteria: '1 Tam Hatim',
      ),
      Badge(
        id: 'hatim_3_completed',
        category: 'Kuran',
        name: 'Hatim Muhafızı',
        description: '3 tam hatmi başarıyla tamamlayıp muhafız olun.',
        iconPath: 'assets/images/badge_hatim_3.png',
        emoji: '👑',
        glowColor: const Color(0xFFFFD700),
        criteria: '3 Tam Hatim',
      ),
      Badge(
        id: 'hatim_1_month',
        category: 'Kuran',
        name: 'Hızlı Hatim',
        description: 'Herhangi bir hatmi 30 gün veya daha kısa sürede tamamlayarak bu taç rozete hak kazanın.',
        iconPath: 'assets/images/badge_hatim_fast.png',
        emoji: '⚡',
        glowColor: const Color(0xFFFFD700),
        criteria: '1 Ayda Tam Hatim',
      ),
    ];
  }

  static List<Badge> createIrfanBadges() {
    return <Badge>[
      Badge(
        id: 'irfan_first_step',
        category: 'Irfan',
        name: 'İlim Yolcusu',
        description: 'İrfan Meydanı\'nda ilk sorunuzu çözerek ilim yolculuğuna adım atın.',
        iconPath: 'assets/images/badge_quran_first.png',
        emoji: '🕯️',
        glowColor: const Color(0xFF26A69A),
        criteria: 'İlk İrfan Sorusu',
      ),
      Badge(
        id: 'irfan_daily_7',
        category: 'Irfan',
        name: 'Hikmet Müdavimi',
        description: '7 gün üst üste Günün 5 İrfan Sorusu halkasını tamamlayın.',
        iconPath: 'assets/images/badge_quran_10.png',
        emoji: '🔥',
        glowColor: const Color(0xFFFF9800),
        criteria: '7 Gün İrfan Serisi',
        targetDays: 7,
      ),
      Badge(
        id: 'irfan_farz_32',
        category: 'Irfan',
        name: '32 Farz Muhafızı',
        description: '32 Farz & İlmihal alanında 25 doğru cevaba ulaşarak temel fıkıh bilgisini pekiştirin.',
        iconPath: 'assets/images/badge_hatim.png',
        emoji: '🕌',
        glowColor: const Color(0xFF2E7D32),
        criteria: '25 İlmihal Doğrusu',
        targetReadCount: 25,
      ),
      Badge(
        id: 'irfan_scholar_50',
        category: 'Irfan',
        name: 'İrfan Ehli',
        description: 'İrfan Meydanı\'nda toplam 50 doğru cevaba ulaşarak ilim halkalarında derinleşin.',
        iconPath: 'assets/images/badge_quran_100.png',
        emoji: '📜',
        glowColor: const Color(0xFF1565C0),
        criteria: '50 Doğru Cevap',
        targetReadCount: 50,
      ),
      Badge(
        id: 'irfan_sm2_master',
        category: 'Irfan',
        name: 'Hafıza Mektebi',
        description: 'SM-2 Hafıza Tekrarı modunda 10 soruyu pekiştirin veya 100 doğru cevaba ulaşın.',
        iconPath: 'assets/images/badge_hatim_3.png',
        emoji: '🧠',
        glowColor: const Color(0xFF8E24AA),
        criteria: '10 SM-2 Tekrarı',
        targetReadCount: 10,
      ),
    ];
  }

  static List<Badge> createHafizlikBadges() {
    return <Badge>[
      Badge(
        id: 'hifz_first_page',
        category: 'Hafizlik',
        name: 'İlk Sayfa Nuru',
        description: 'Hafızlık yolculuğunda ilk sayfanızı Pişmiş veya Has seviyesine çıkarın.',
        iconPath: 'assets/images/badge_quran_first.png',
        emoji: '🌱',
        glowColor: const Color(0xFF10B981),
        criteria: '1 Sayfa Ezber',
        targetReadCount: 1,
      ),
      Badge(
        id: 'hifz_5_pages',
        category: 'Hafizlik',
        name: 'Sebak Müdavimi',
        description: '5 farklı Mushaf sayfasını Pişmiş veya Has seviyesine ulaştırın.',
        iconPath: 'assets/images/badge_quran_10.png',
        emoji: '📖',
        glowColor: const Color(0xFF0D9488),
        criteria: '5 Sayfa Ezber',
        targetReadCount: 5,
      ),
      Badge(
        id: 'hifz_first_has',
        category: 'Hafizlik',
        name: 'İlk Has Muhafızı',
        description: 'En az 1 sayfayı 5 ardışık tekrarla Has (🟢) seviyesine yükseltin.',
        iconPath: 'assets/images/badge_quran_100.png',
        emoji: '🟢',
        glowColor: const Color(0xFF2E7D32),
        criteria: '1 Has Sayfa',
        targetReadCount: 1,
      ),
      Badge(
        id: 'hifz_mulk_surah',
        category: 'Hafizlik',
        name: 'Mülk Hâfızı',
        description: 'Mülk Sûresi sayfalarını (562–564) ezber planında sağlamlaştırın.',
        iconPath: 'assets/images/badge_mulk.png',
        emoji: '🌙',
        glowColor: const Color(0xFF1565C0),
        criteria: 'Mülk (3 Sayfa)',
        targetReadCount: 3,
      ),
      Badge(
        id: 'hifz_yasin_surah',
        category: 'Hafizlik',
        name: 'Yâsîn Hâfızı',
        description: 'Kur’an’ın kalbi Yâsîn Sûresi’ni (440–445) ezberleyerek muhafaza edin.',
        iconPath: 'assets/images/badge_quran_10.png',
        emoji: '💚',
        glowColor: const Color(0xFF00897B),
        criteria: 'Yâsîn (6 Sayfa)',
        targetReadCount: 6,
      ),
      Badge(
        id: 'hifz_amma_juz',
        category: 'Hafizlik',
        name: 'Amme Cüzü Muhafızı',
        description: '30. Cüzün tamamını (582–604. sayfalar) Pişmiş veya Has seviyesinde tamamlayın.',
        iconPath: 'assets/images/badge_naba.png',
        emoji: '☀️',
        glowColor: const Color(0xFFEF6C00),
        criteria: '23 Sayfa (30. Cüz)',
        targetReadCount: 23,
      ),
      Badge(
        id: 'hifz_streak_7',
        category: 'Hafizlik',
        name: '7 Gün Hıfz İstikrarı',
        description: '7 gün üst üste günlük hafızlık tekrarı veya yeni ders tamamlayın.',
        iconPath: 'assets/images/badge_quran_10.png',
        emoji: '🔥',
        glowColor: const Color(0xFFF59E0B),
        criteria: '7 Gün Hıfz Serisi',
        targetDays: 7,
      ),
      Badge(
        id: 'hifz_streak_30',
        category: 'Hafizlik',
        name: '30 Gün Kesintisiz Vird',
        description: '30 gün kesintisiz hafızlık tekrar virdini sürdürün.',
        iconPath: 'assets/images/badge_hatim.png',
        emoji: '⚡',
        glowColor: const Color(0xFFFFD700),
        criteria: '30 Gün Hıfz Serisi',
        targetDays: 30,
      ),
      Badge(
        id: 'hifz_first_juz',
        category: 'Hafizlik',
        name: 'İlk Cüz & 1. Dönüş',
        description: '20 Has sayfa veya 30 aktif sayfayı muhafaza ederek ilk dönüşü tamamlayın.',
        iconPath: 'assets/images/badge_hatim_3.png',
        emoji: '🕌',
        glowColor: const Color(0xFF6366F1),
        criteria: '20 Has / 30 Sayfa',
        targetReadCount: 20,
      ),
      Badge(
        id: 'hifz_mistake_hunter',
        category: 'Hafizlik',
        name: 'Hata Avcısı',
        description: 'En az 10 FSRS tekrarı tamamlayıp %85 üzeri hafıza sağlığına ulaşın.',
        iconPath: 'assets/images/badge_sleep.png',
        emoji: '🛡️',
        glowColor: const Color(0xFF8E24AA),
        criteria: '10 Tekrar · %85 Sağlık',
        targetReadCount: 10,
      ),
    ];
  }
}
