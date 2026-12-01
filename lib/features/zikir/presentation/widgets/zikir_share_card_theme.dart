import 'package:flutter/material.dart';

/// Formats available for the share card
enum ZikirShareCardFormat {
  story9x16,
  square1x1,
}

/// Themes available for the spiritual share card (Tahrir-inspired warm & serene palettes)
enum ZikirShareCardTheme {
  fajrDawn, // Tahrir Parşömeni (Varsayılan Sıcak Krem)
  emeraldSufi, // Adaçayı & Zeytin (Ferah Yeşil Parşömen)
  turquoiseDome, // Fildişi Sahife (Kırık Beyaz & Antik Altın)
  roseAmber, // Şafak Gülzârı (Sıcak Gül Kurusu)
  midnightGold, // Huzur Zümrüdü (Dingin Koyu Zümrüt)
  royalAmethyst, // Gece Mürekkebi (Minimalist Koyu Antrasit)
}

/// Typography presets
enum ZikirShareTypographyStyle {
  modernOutfit,
  classicAmiri,
  royalCinzel,
}

/// Minimalist frame/accent presets
enum ZikirSharePatternStyle {
  mihrapSufi,
  seljukStar,
  minimalGlow,
}

class ZikirShareThemeData {
  final String id;
  final String nameTr;
  final String nameEn;
  final List<Color> gradientColors;
  final Color accentColor;
  final Color arabicColor;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color borderColor;
  final Color badgeBg;
  final Color badgeBorder;
  final Color watermarkColor;
  final Color cardBg;
  final bool isLight;

  const ZikirShareThemeData({
    required this.id,
    required this.nameTr,
    required this.nameEn,
    required this.gradientColors,
    required this.accentColor,
    required this.arabicColor,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.borderColor,
    required this.badgeBg,
    required this.badgeBorder,
    required this.watermarkColor,
    required this.cardBg,
    this.isLight = true,
  });

  /// 1. Tahrir Parşömeni (Varsayılan — Tahrir projesindeki sıcak krem parşömen ve kiremit vurgu)
  static const ZikirShareThemeData fajrDawn = ZikirShareThemeData(
    id: 'parchment',
    nameTr: 'Parşömen',
    nameEn: 'Parchment',
    gradientColors: [Color(0xFFF7EEDB), Color(0xFFF3E6CE)],
    accentColor: Color(0xFFA64B2A),
    arabicColor: Color(0xFF2D2016),
    primaryTextColor: Color(0xFF382A1E),
    secondaryTextColor: Color(0xFF6B5848),
    borderColor: Color(0xFFDFD1B8),
    badgeBg: Color(0xFFEFE2C8),
    badgeBorder: Color(0xFFD5C3A3),
    watermarkColor: Color(0xFF6B5848),
    cardBg: Color(0xFFFDF8EE),
    isLight: true,
  );

  /// 2. Adaçayı & Zeytin (Ferah, samimi açık yeşil parşömen)
  static const ZikirShareThemeData emeraldSufi = ZikirShareThemeData(
    id: 'emerald',
    nameTr: 'Adaçayı',
    nameEn: 'Sage Olive',
    gradientColors: [Color(0xFFF0F5F1), Color(0xFFE5EEE7)],
    accentColor: Color(0xFF2E6F52),
    arabicColor: Color(0xFF18281F),
    primaryTextColor: Color(0xFF1E2F26),
    secondaryTextColor: Color(0xFF52665B),
    borderColor: Color(0xFFCFDCD2),
    badgeBg: Color(0xFFE2ECE5),
    badgeBorder: Color(0xFFBDD0C2),
    watermarkColor: Color(0xFF52665B),
    cardBg: Color(0xFFF7FAF8),
    isLight: true,
  );

  /// 3. Fildişi Sahife (Temiz kitap kağıdı ve antik altın)
  static const ZikirShareThemeData turquoiseDome = ZikirShareThemeData(
    id: 'ivory',
    nameTr: 'Fildişi',
    nameEn: 'Ivory Page',
    gradientColors: [Color(0xFFFAF8F3), Color(0xFFF2ECE1)],
    accentColor: Color(0xFF966B26),
    arabicColor: Color(0xFF211B14),
    primaryTextColor: Color(0xFF282119),
    secondaryTextColor: Color(0xFF6E5F50),
    borderColor: Color(0xFFE3D9C6),
    badgeBg: Color(0xFFEFE8DA),
    badgeBorder: Color(0xFFD8CEB8),
    watermarkColor: Color(0xFF6E5F50),
    cardBg: Color(0xFFFFFFFF),
    isLight: true,
  );

  /// 4. Şafak Gülzârı (Sıcak gül kurusu & toprak tonu)
  static const ZikirShareThemeData roseAmber = ZikirShareThemeData(
    id: 'rose',
    nameTr: 'Gülzâr',
    nameEn: 'Rose Dawn',
    gradientColors: [Color(0xFFFBF2EF), Color(0xFFF4E5E0)],
    accentColor: Color(0xFFA04637),
    arabicColor: Color(0xFF2C1A17),
    primaryTextColor: Color(0xFF34201C),
    secondaryTextColor: Color(0xFF73544E),
    borderColor: Color(0xFFE6D1CB),
    badgeBg: Color(0xFFF2DFD9),
    badgeBorder: Color(0xFFDCC2BA),
    watermarkColor: Color(0xFF73544E),
    cardBg: Color(0xFFFEF9F7),
    isLight: true,
  );

  /// 5. Huzur Zümrüdü (Dingin koyu zümrüt & altın)
  static const ZikirShareThemeData midnightGold = ZikirShareThemeData(
    id: 'midnight',
    nameTr: 'Zümrüt Gece',
    nameEn: 'Serene Emerald',
    gradientColors: [Color(0xFF142822), Color(0xFF0E1D18)],
    accentColor: Color(0xFFD4AF37),
    arabicColor: Color(0xFFF7F2E8),
    primaryTextColor: Color(0xFFF4EFE6),
    secondaryTextColor: Color(0xFFA7BDB4),
    borderColor: Color(0xFF2A473D),
    badgeBg: Color(0xFF1B332B),
    badgeBorder: Color(0xFF34594C),
    watermarkColor: Color(0xFFA7BDB4),
    cardBg: Color(0xFF193028),
    isLight: false,
  );

  /// 6. Gece Mürekkebi (Minimalist koyu antrasit)
  static const ZikirShareThemeData royalAmethyst = ZikirShareThemeData(
    id: 'ink',
    nameTr: 'Mürekkep',
    nameEn: 'Night Ink',
    gradientColors: [Color(0xFF181A20), Color(0xFF121418)],
    accentColor: Color(0xFFD49B54),
    arabicColor: Color(0xFFF5EFE6),
    primaryTextColor: Color(0xFFF2ECE1),
    secondaryTextColor: Color(0xFFA0A5B1),
    borderColor: Color(0xFF2E323C),
    badgeBg: Color(0xFF20232B),
    badgeBorder: Color(0xFF363B47),
    watermarkColor: Color(0xFFA0A5B1),
    cardBg: Color(0xFF1E2128),
    isLight: false,
  );

  static ZikirShareThemeData fromEnum(ZikirShareCardTheme theme) {
    switch (theme) {
      case ZikirShareCardTheme.fajrDawn:
        return fajrDawn;
      case ZikirShareCardTheme.emeraldSufi:
        return emeraldSufi;
      case ZikirShareCardTheme.turquoiseDome:
        return turquoiseDome;
      case ZikirShareCardTheme.roseAmber:
        return roseAmber;
      case ZikirShareCardTheme.midnightGold:
        return midnightGold;
      case ZikirShareCardTheme.royalAmethyst:
        return royalAmethyst;
    }
  }

  /// Varsayılan olarak Tahrir Parşömeni ve açık/samimi temaları seçer
  static ZikirShareCardTheme themeForGoalOrTask({
    String? goalType,
    String? taskType,
    String? category,
    bool isGold = false,
  }) {
    if (isGold) return ZikirShareCardTheme.turquoiseDome;
    final key =
        '${goalType ?? ''} ${taskType ?? ''} ${category ?? ''}'.toLowerCase();
    if (key.contains('kuran') ||
        key.contains('kur\'an') ||
        key.contains('kur’an') ||
        key.contains('hatim') ||
        key.contains('tilavet') ||
        key.contains('ayet') ||
        key.contains('âyet')) {
      return ZikirShareCardTheme.fajrDawn;
    }
    if (key.contains('salavat') ||
        key.contains('salat') ||
        key.contains('gül') ||
        key.contains('rose') ||
        key.contains('dua')) {
      return ZikirShareCardTheme.roseAmber;
    }
    if (key.contains('namaz') || key.contains('vakit')) {
      return ZikirShareCardTheme.emeraldSufi;
    }
    return ZikirShareCardTheme.fajrDawn;
  }
}

/// Backward-compatible minimalist painters used by dashboard cards
class IslamicArchPainter extends CustomPainter {
  final Color color;
  final Color accentColor;

  IslamicArchPainter({required this.color, required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    // Minimalist Tahrir aesthetic: no heavy mosque silhouette clutter
  }

  @override
  bool shouldRepaint(covariant IslamicArchPainter oldDelegate) => false;
}

class SufiDervishPainter extends CustomPainter {
  final Color accentColor;
  final bool isStory;

  SufiDervishPainter({required this.accentColor, required this.isStory});

  @override
  void paint(Canvas canvas, Size size) {
    // Minimalist Tahrir aesthetic: no dark silhouette clutter
  }

  @override
  bool shouldRepaint(covariant SufiDervishPainter oldDelegate) => false;
}

class IslamicPatternPainter extends CustomPainter {
  final Color color;
  final Color accentColor;
  final ZikirSharePatternStyle patternStyle;

  IslamicPatternPainter({
    required this.color,
    required this.accentColor,
    this.patternStyle = ZikirSharePatternStyle.mihrapSufi,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Minimalist Tahrir aesthetic: clean parchment surface
  }

  @override
  bool shouldRepaint(covariant IslamicPatternPainter oldDelegate) => false;
}
