import 'package:flutter/material.dart';

/// Kütüphane rafındaki kitap kategorileri
enum IslamicBookCategory {
  quran,
  meal,
  tafseer,
  hadith,
  risale,
}

extension IslamicBookCategoryExt on IslamicBookCategory {
  String get label {
    switch (this) {
      case IslamicBookCategory.quran:
        return 'Kur’ân-ı Kerîm';
      case IslamicBookCategory.meal:
        return 'Meâller';
      case IslamicBookCategory.tafseer:
        return 'Tefsirler';
      case IslamicBookCategory.hadith:
        return 'Kütüb-i Sitte & Hadis';
      case IslamicBookCategory.risale:
        return 'Risale-i Nur Külliyatı';
    }
  }
}

/// Klasik İslâmî Cilt ve Tezhip Renk Paleti
class BookCoverPalette {
  final int index;
  final String name;
  final Color primaryLeather;
  final Color secondaryLeather;
  final Color goldAccent;
  final Color spineColor;
  final Color textColor;

  const BookCoverPalette({
    required this.index,
    required this.name,
    required this.primaryLeather,
    required this.secondaryLeather,
    required this.goldAccent,
    required this.spineColor,
    this.textColor = const Color(0xFFFDF8EE),
  });

  static const List<BookCoverPalette> palettes = [
    BookCoverPalette(
      index: 0,
      name: 'Hünkâr Zümrüdü',
      primaryLeather: Color(0xFF123F30),
      secondaryLeather: Color(0xFF0A241B),
      goldAccent: Color(0xFFD4AF37),
      spineColor: Color(0xFF0E3226),
    ),
    BookCoverPalette(
      index: 1,
      name: 'Osmanlı Yakutu',
      primaryLeather: Color(0xFF4E141C),
      secondaryLeather: Color(0xFF2B090E),
      goldAccent: Color(0xFFE5C158),
      spineColor: Color(0xFF3B0E15),
    ),
    BookCoverPalette(
      index: 2,
      name: 'Semerkand Lâciverdi',
      primaryLeather: Color(0xFF162944),
      secondaryLeather: Color(0xFF0C1728),
      goldAccent: Color(0xFFDFB85C),
      spineColor: Color(0xFF102036),
    ),
    BookCoverPalette(
      index: 3,
      name: 'Kâbe Kisvesi',
      primaryLeather: Color(0xFF1C1C20),
      secondaryLeather: Color(0xFF0F0F12),
      goldAccent: Color(0xFFD4AF37),
      spineColor: Color(0xFF141417),
    ),
    BookCoverPalette(
      index: 4,
      name: 'Endülüs Kehribarı',
      primaryLeather: Color(0xFF523214),
      secondaryLeather: Color(0xFF301C0A),
      goldAccent: Color(0xFFF0C96B),
      spineColor: Color(0xFF3F250E),
    ),
    BookCoverPalette(
      index: 5,
      name: 'Uhud Turkuazı',
      primaryLeather: Color(0xFF134047),
      secondaryLeather: Color(0xFF0A2327),
      goldAccent: Color(0xFFD6B45A),
      spineColor: Color(0xFF0E3136),
    ),
    BookCoverPalette(
      index: 6,
      name: 'Buhara Mürdümü',
      primaryLeather: Color(0xFF3B1A3D),
      secondaryLeather: Color(0xFF200D22),
      goldAccent: Color(0xFFE2BE62),
      spineColor: Color(0xFF2C122E),
    ),
    BookCoverPalette(
      index: 7,
      name: 'Tahrir Deri Kahvesi',
      primaryLeather: Color(0xFF4A3321),
      secondaryLeather: Color(0xFF2A1C11),
      goldAccent: Color(0xFFE6C675),
      spineColor: Color(0xFF382618),
    ),
  ];

  static BookCoverPalette byIndex(int idx) {
    return palettes[idx.clamp(0, palettes.length - 1)];
  }
}

/// Külliyat rafındaki tek bir kitabın modeli
class IslamicShelfBook {
  final String id;
  final String title;
  final String shortTitle;
  final String author;
  final String subtitle;
  final IslamicBookCategory category;
  final int shelfNumber;
  final int sortOrder;
  final bool isVisible;

  /// Okuma ilerlemesi (1..totalPages)
  final int currentPage;
  final int totalPages;
  final bool hasStartedReading;
  final int lastReadAtMs;

  /// Cilt/Sırt özelleştirme alanları (İkonsuz klasik cilt)
  final int paletteIndex;
  final int coverStyle; // 0: Osmanlı Şemse, 1: Kemerli Mihrap, 2: Minimalist Tahrir, 3: Hendese
  final String emblem;

  /// Bağlı veri kaynağı (mushaf, meal sourceId, tafseer sourceId, hadith veya risale sourceKey)
  final String sourceKey;

  const IslamicShelfBook({
    required this.id,
    required this.title,
    required this.shortTitle,
    required this.author,
    required this.subtitle,
    required this.category,
    this.shelfNumber = 2,
    required this.sortOrder,
    this.isVisible = false,
    this.currentPage = 1,
    required this.totalPages,
    this.hasStartedReading = false,
    this.lastReadAtMs = 0,
    required this.paletteIndex,
    this.coverStyle = 0,
    this.emblem = '',
    required this.sourceKey,
  });

  double get progressFraction {
    if (!hasStartedReading || totalPages <= 0) return 0.0;
    return (currentPage / totalPages).clamp(0.0, 1.0);
  }

  int get progressPercent {
    if (!hasStartedReading || totalPages <= 0) return 0;
    final pct = ((currentPage / totalPages) * 100).round();
    return pct.clamp(1, 100);
  }

  BookCoverPalette get palette => BookCoverPalette.byIndex(paletteIndex);

  IslamicShelfBook copyWith({
    String? title,
    String? shortTitle,
    String? author,
    String? subtitle,
    IslamicBookCategory? category,
    int? shelfNumber,
    int? sortOrder,
    bool? isVisible,
    int? currentPage,
    int? totalPages,
    bool? hasStartedReading,
    int? lastReadAtMs,
    int? paletteIndex,
    int? coverStyle,
    String? emblem,
    String? sourceKey,
  }) {
    return IslamicShelfBook(
      id: id,
      title: title ?? this.title,
      shortTitle: shortTitle ?? this.shortTitle,
      author: author ?? this.author,
      subtitle: subtitle ?? this.subtitle,
      category: category ?? this.category,
      shelfNumber: shelfNumber ?? this.shelfNumber,
      sortOrder: sortOrder ?? this.sortOrder,
      isVisible: isVisible ?? this.isVisible,
      currentPage: currentPage ?? this.currentPage,
      totalPages: totalPages ?? this.totalPages,
      hasStartedReading: hasStartedReading ?? this.hasStartedReading,
      lastReadAtMs: lastReadAtMs ?? this.lastReadAtMs,
      paletteIndex: paletteIndex ?? this.paletteIndex,
      coverStyle: coverStyle ?? this.coverStyle,
      emblem: emblem ?? this.emblem,
      sourceKey: sourceKey ?? this.sourceKey,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'shelfNumber': shelfNumber,
        'sortOrder': sortOrder,
        'isVisible': isVisible,
        'currentPage': currentPage,
        'totalPages': totalPages,
        'hasStartedReading': hasStartedReading,
        'lastReadAtMs': lastReadAtMs,
        'paletteIndex': paletteIndex,
        'coverStyle': coverStyle,
      };
}
