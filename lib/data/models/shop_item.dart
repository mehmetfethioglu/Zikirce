import 'package:flutter/material.dart';

enum ShopCategory {
  shareTheme,
  boardTheme,
  sealBadge,
  quotePack,
  streakFreeze,
  companionAccessory,
}

@immutable
class CompanionAccessorySpec {
  const CompanionAccessorySpec({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.price,
    required this.icon,
    required this.color,
  });

  final String id;
  final String title;
  final String subtitle;
  final int price;
  final IconData icon;
  final Color color;
}

@immutable
class ShareCardThemeSpec {
  const ShareCardThemeSpec({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.price,
    required this.bgStart,
    required this.bgEnd,
    required this.glow,
    required this.ink,
    required this.muted,
    required this.accent,
    required this.hairline,
    required this.tagline,
  });

  final String id;
  final String title;
  final String subtitle;
  final int price;
  final Color bgStart;
  final Color bgEnd;
  final Color glow;
  final Color ink;
  final Color muted;
  final Color accent;
  final Color hairline;
  final String tagline;
}

@immutable
class BoardThemeSpec {
  const BoardThemeSpec({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.price,
    required this.tintLight,
    required this.tintDark,
    required this.accentLight,
    required this.accentDark,
  });

  final String id;
  final String title;
  final String subtitle;
  final int price;
  final Color tintLight;
  final Color tintDark;
  final Color accentLight;
  final Color accentDark;
}

@immutable
class SealBadgeSpec {
  const SealBadgeSpec({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.price,
    required this.icon,
    required this.color,
  });

  final String id;
  final String title;
  final String subtitle;
  final int price;
  final IconData icon;
  final Color color;
}

/// Open-Closed registry for all unlockable themes and rank seals in Atölye.
abstract final class ShopCatalog {
  static const String defaultShareThemeId = 'editorial_emerald';
  static const String defaultBoardThemeId = 'classic_paper';
  static const String defaultSealId = 'seal_mubtedi';
  static const String defaultPackId = 'rn_sozler';
  static const String defaultCompanionAccessoryId = 'acc_none';
  static const int streakFreezePrice = 100;

  static const Set<String> defaultUnlockedPackIds = {
    'rn_sozler',
    'rn_mektubat',
    'rn_lemalar',
  };

  static const Set<String> defaultOwnedIds = {
    defaultShareThemeId,
    'editorial_paper',
    defaultBoardThemeId,
    defaultSealId,
    defaultCompanionAccessoryId,
  };

  static const List<ShareCardThemeSpec> shareThemes = [
    ShareCardThemeSpec(
      id: 'editorial_emerald',
      title: 'Zümrüt Baskı',
      subtitle: 'Derin orman yeşili, fildişi tipografi',
      price: 0,
      bgStart: Color(0xFF0A3127),
      bgEnd: Color(0xFF061E18),
      glow: Color(0x405CE0A8),
      ink: Color(0xFFF6F2E8),
      muted: Color(0xFFBAC8C2),
      accent: Color(0xFF6AE4AF),
      hairline: Color(0xFF1D4F42),
      tagline: 'ÖZEL BASKI',
    ),
    ShareCardThemeSpec(
      id: 'editorial_paper',
      title: 'Sıcak Kâğıt',
      subtitle: 'Mat dergi kâğıdı, mürekkep siyahı',
      price: 0,
      bgStart: Color(0xFFFBF8F1),
      bgEnd: Color(0xFFF2ECE0),
      glow: Color(0x28C27829),
      ink: Color(0xFF191815),
      muted: Color(0xFF6B655B),
      accent: Color(0xFF2A6B5C),
      hairline: Color(0xFFE0D8C8),
      tagline: 'EDİTORYAL',
    ),
    ShareCardThemeSpec(
      id: 'editorial_obsidian',
      title: 'Gece Mürekkebi',
      subtitle: 'Kömür siyahı ve sıcak kehribar',
      price: 120,
      bgStart: Color(0xFF1C1B18),
      bgEnd: Color(0xFF100F0D),
      glow: Color(0x33E09B4B),
      ink: Color(0xFFF4EFE6),
      muted: Color(0xFFA9A093),
      accent: Color(0xFFE5A454),
      hairline: Color(0xFF33302A),
      tagline: 'GECE SERİSİ',
    ),
    ShareCardThemeSpec(
      id: 'editorial_terracotta',
      title: 'Kızıl Günbatımı',
      subtitle: 'Toprak kırmızısı ve krem harfler',
      price: 160,
      bgStart: Color(0xFF5D251C),
      bgEnd: Color(0xFF39140E),
      glow: Color(0x38F2B088),
      ink: Color(0xFFFDF5EE),
      muted: Color(0xFFE1C3B5),
      accent: Color(0xFFF4B88E),
      hairline: Color(0xFF7D392E),
      tagline: 'GÜNBATIMI',
    ),
    ShareCardThemeSpec(
      id: 'editorial_cobalt',
      title: 'Gece Laciverdi',
      subtitle: 'Safir derinliği ve gümüş ışıltı',
      price: 200,
      bgStart: Color(0xFF112340),
      bgEnd: Color(0xFF0A1426),
      glow: Color(0x3680B5FF),
      ink: Color(0xFFF2F5FA),
      muted: Color(0xFFB0BED4),
      accent: Color(0xFF8CC0FF),
      hairline: Color(0xFF243B61),
      tagline: 'SAFİR BASKI',
    ),
    ShareCardThemeSpec(
      id: 'editorial_marble',
      title: 'Mermer & Altın',
      subtitle: 'Parlak taş dokusu, ince varak çizgiler',
      price: 260,
      bgStart: Color(0xFFEDE8DE),
      bgEnd: Color(0xFFDED6C6),
      glow: Color(0x38C6923A),
      ink: Color(0xFF1D1B16),
      muted: Color(0xFF665E4F),
      accent: Color(0xFFA86F1E),
      hairline: Color(0xFFCDC2AE),
      tagline: 'KOLEKSİYON',
    ),
  ];

  static const List<BoardThemeSpec> boardThemes = [
    BoardThemeSpec(
      id: 'classic_paper',
      title: 'Klasik Kâğıt',
      subtitle: 'Doğal fildişi ve dingin zümrüt',
      price: 0,
      tintLight: Color(0xFFFAF8F3),
      tintDark: Color(0xFF141412),
      accentLight: Color(0xFF2A6B5C),
      accentDark: Color(0xFF4DA58E),
    ),
    BoardThemeSpec(
      id: 'amber_library',
      title: 'Kehribar Kütüphane',
      subtitle: 'Sıcak okuma lambası atmosferi',
      price: 140,
      tintLight: Color(0xFFFBF4E8),
      tintDark: Color(0xFF1D1710),
      accentLight: Color(0xFFB3651B),
      accentDark: Color(0xFFE59D52),
    ),
    BoardThemeSpec(
      id: 'sage_garden',
      title: 'Adaçayı Huzuru',
      subtitle: 'Ferahlık veren yumuşak yeşil ton',
      price: 180,
      tintLight: Color(0xFFF0F6F2),
      tintDark: Color(0xFF101915),
      accentLight: Color(0xFF2E7D5B),
      accentDark: Color(0xFF62C398),
    ),
    BoardThemeSpec(
      id: 'midnight_ink',
      title: 'Gece Mürekkebi',
      subtitle: 'Odaklı, derin arduvaz havası',
      price: 220,
      tintLight: Color(0xFFF1F3F7),
      tintDark: Color(0xFF11151E),
      accentLight: Color(0xFF37538C),
      accentDark: Color(0xFF7CA4F0),
    ),
    BoardThemeSpec(
      id: 'bosphorus_slate',
      title: 'Boğaz Taşı',
      subtitle: 'Serin turkuaz ve taş dokusu',
      price: 260,
      tintLight: Color(0xFFEFF5F7),
      tintDark: Color(0xFF0F191C),
      accentLight: Color(0xFF1F6E7D),
      accentDark: Color(0xFF59B8C9),
    ),
  ];

  static const List<SealBadgeSpec> sealBadges = [
    SealBadgeSpec(
      id: 'seal_mubtedi',
      title: 'Mübtedî',
      subtitle: 'Kelime yolculuğunun ilk adımı',
      price: 0,
      icon: Icons.eco_outlined,
      color: Color(0xFF2A6B5C),
    ),
    SealBadgeSpec(
      id: 'seal_katip',
      title: 'Kâtip',
      subtitle: 'Sözlerin izini süren kalem ehli',
      price: 150,
      icon: Icons.edit_note_rounded,
      color: Color(0xFFB3651B),
    ),
    SealBadgeSpec(
      id: 'seal_edip',
      title: 'Edip',
      subtitle: 'İnce mânâları çözen üslup ustası',
      price: 300,
      icon: Icons.auto_stories_rounded,
      color: Color(0xFF37538C),
    ),
    SealBadgeSpec(
      id: 'seal_allame',
      title: 'Allâme',
      subtitle: 'Cühela hazinesinin zirve mührü',
      price: 500,
      icon: Icons.workspace_premium_rounded,
      color: Color(0xFF9C6615),
    ),
  ];

  static const List<CompanionAccessorySpec> companionAccessories = [
    CompanionAccessorySpec(
      id: 'acc_none',
      title: 'Sade Kâtip',
      subtitle: 'Klasik yalın medrese görünümü',
      price: 0,
      icon: Icons.person_outline_rounded,
      color: Color(0xFF53968C),
    ),
    CompanionAccessorySpec(
      id: 'acc_golden_quill',
      title: 'Altın Divit',
      subtitle: 'Yoldaşın elinde parlayan altın kalem',
      price: 120,
      icon: Icons.edit_rounded,
      color: Color(0xFFE59A1A),
    ),
    CompanionAccessorySpec(
      id: 'acc_emerald_cloak',
      title: 'Zümrüt Cübbe',
      subtitle: 'İşlemeli zümrüt hikmet cübbesi',
      price: 180,
      icon: Icons.checkroom_rounded,
      color: Color(0xFF16B886),
    ),
    CompanionAccessorySpec(
      id: 'acc_hudhud',
      title: 'Hüdhüd Yoldaşı',
      subtitle: 'Omzunda uçan bilge Hüdhüd kuşu',
      price: 260,
      icon: Icons.flutter_dash_rounded,
      color: Color(0xFF38BDF8),
    ),
    CompanionAccessorySpec(
      id: 'acc_dome_halo',
      title: 'Hikmet Halesi',
      subtitle: 'Yoldaşın ardında parlayan yıldız halesi',
      price: 340,
      icon: Icons.auto_awesome_rounded,
      color: Color(0xFFE7A84E),
    ),
  ];

  static ShareCardThemeSpec shareThemeById(String id) {
    for (final t in shareThemes) {
      if (t.id == id) return t;
    }
    return shareThemes.first;
  }

  static BoardThemeSpec boardThemeById(String id) {
    for (final b in boardThemes) {
      if (b.id == id) return b;
    }
    return boardThemes.first;
  }

  static SealBadgeSpec sealBadgeById(String id) {
    for (final s in sealBadges) {
      if (s.id == id) return s;
    }
    return sealBadges.first;
  }

  static CompanionAccessorySpec companionAccessoryById(String id) {
    for (final c in companionAccessories) {
      if (c.id == id) return c;
    }
    return companionAccessories.first;
  }

  static (ShopCategory, int)? metaForItem(String id) {
    for (final t in shareThemes) {
      if (t.id == id) return (ShopCategory.shareTheme, t.price);
    }
    for (final b in boardThemes) {
      if (b.id == id) return (ShopCategory.boardTheme, b.price);
    }
    for (final s in sealBadges) {
      if (s.id == id) return (ShopCategory.sealBadge, s.price);
    }
    for (final c in companionAccessories) {
      if (c.id == id) return (ShopCategory.companionAccessory, c.price);
    }
    return null;
  }
}
