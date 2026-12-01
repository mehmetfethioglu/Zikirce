import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Kitap İçi Font ve Sayfa Düzeni Ayarları Modeli (Tahrir Standardı)
class IslamicBookReaderSettings {
  /// 0: Parşömen (#FBF3E2), 1: Klasik Sahife (#F8F9FA), 2: Safir Gece (#0D1B2A),
  /// 3: Zümrüt (#0C201B), 4: Tam Siyah AMOLED (#000000)
  final int themeIndex;
  final String fontFamily;
  final double arabicFontSize;
  final double turkishFontSize;
  final double lineHeight;
  final double horizontalMargin;
  final bool justifyText;
  final bool showArabicText;
  final bool isFlowingBookLayout;
  final bool showLugatWords;
  final bool isRahleSpreadMode;

  const IslamicBookReaderSettings({
    this.themeIndex = 0,
    this.fontFamily = 'Merriweather',
    this.arabicFontSize = 24.0,
    this.turkishFontSize = 16.5,
    this.lineHeight = 1.65,
    this.horizontalMargin = 20.0,
    this.justifyText = true,
    this.showArabicText = true,
    this.isFlowingBookLayout = true,
    this.showLugatWords = true,
    this.isRahleSpreadMode = false,
  });

  Color get backgroundColor => switch (themeIndex) {
        0 => const Color(0xFFFBF3E2),
        1 => const Color(0xFFF8F9FA),
        2 => const Color(0xFF0D1B2A),
        3 => const Color(0xFF0C201B),
        4 => const Color(0xFF000000),
        _ => const Color(0xFFFBF3E2),
      };

  Color get cardColor => switch (themeIndex) {
        0 => const Color(0xFFF5E8CE),
        1 => const Color(0xFFFFFFFF),
        2 => const Color(0xFF14273D),
        3 => const Color(0xFF132E27),
        4 => const Color(0xFF121212),
        _ => const Color(0xFFF5E8CE),
      };

  Color get textColor => switch (themeIndex) {
        0 => const Color(0xFF2B1E16),
        1 => const Color(0xFF1E242B),
        2 => const Color(0xFFE5ECF4),
        3 => const Color(0xFFE6F2EE),
        4 => const Color(0xFFE8E6E3),
        _ => const Color(0xFF2B1E16),
      };

  Color get accentColor => switch (themeIndex) {
        0 => const Color(0xFF8C5828),
        1 => const Color(0xFF1B5E4A),
        2 || 3 => const Color(0xFFD4AF37),
        4 => const Color(0xFFC5A358),
        _ => const Color(0xFF8C5828),
      };

  bool get isDarkTheme => themeIndex >= 2;

  IslamicBookReaderSettings copyWith({
    int? themeIndex,
    String? fontFamily,
    double? arabicFontSize,
    double? turkishFontSize,
    double? lineHeight,
    double? horizontalMargin,
    bool? justifyText,
    bool? showArabicText,
    bool? isFlowingBookLayout,
    bool? showLugatWords,
    bool? isRahleSpreadMode,
  }) {
    return IslamicBookReaderSettings(
      themeIndex: themeIndex ?? this.themeIndex,
      fontFamily: fontFamily ?? this.fontFamily,
      arabicFontSize: arabicFontSize ?? this.arabicFontSize,
      turkishFontSize: turkishFontSize ?? this.turkishFontSize,
      lineHeight: lineHeight ?? this.lineHeight,
      horizontalMargin: horizontalMargin ?? this.horizontalMargin,
      justifyText: justifyText ?? this.justifyText,
      showArabicText: showArabicText ?? this.showArabicText,
      isFlowingBookLayout: isFlowingBookLayout ?? this.isFlowingBookLayout,
      showLugatWords: showLugatWords ?? this.showLugatWords,
      isRahleSpreadMode: isRahleSpreadMode ?? this.isRahleSpreadMode,
    );
  }

  Map<String, dynamic> toJson() => {
        'themeIndex': themeIndex,
        'fontFamily': fontFamily,
        'arabicFontSize': arabicFontSize,
        'turkishFontSize': turkishFontSize,
        'lineHeight': lineHeight,
        'horizontalMargin': horizontalMargin,
        'justifyText': justifyText,
        'showArabicText': showArabicText,
        'isFlowingBookLayout': isFlowingBookLayout,
        'showLugatWords': showLugatWords,
        'isRahleSpreadMode': isRahleSpreadMode,
      };

  factory IslamicBookReaderSettings.fromJson(Map<String, dynamic> json) {
    return IslamicBookReaderSettings(
      themeIndex: (json['themeIndex'] as num?)?.toInt() ?? 0,
      fontFamily: (json['fontFamily'] as String?) ?? 'Merriweather',
      arabicFontSize: (json['arabicFontSize'] as num?)?.toDouble() ?? 24.0,
      turkishFontSize: (json['turkishFontSize'] as num?)?.toDouble() ?? 16.5,
      lineHeight: (json['lineHeight'] as num?)?.toDouble() ?? 1.65,
      horizontalMargin: (json['horizontalMargin'] as num?)?.toDouble() ?? 20.0,
      justifyText: (json['justifyText'] as bool?) ?? true,
      showArabicText: (json['showArabicText'] as bool?) ?? true,
      isFlowingBookLayout: (json['isFlowingBookLayout'] as bool?) ?? true,
      showLugatWords: (json['showLugatWords'] as bool?) ?? true,
      isRahleSpreadMode: (json['isRahleSpreadMode'] as bool?) ?? false,
    );
  }
}

/// Kitap İçi Font ve Sayfa Düzeni Ayarları Notifier
class IslamicBookReaderSettingsNotifier
    extends StateNotifier<IslamicBookReaderSettings> {
  static const String _prefsKey = 'zikirce_book_reader_settings_v1';

  IslamicBookReaderSettingsNotifier()
      : super(const IslamicBookReaderSettings()) {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw != null && raw.isNotEmpty) {
        state = IslamicBookReaderSettings.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
      }
    } catch (e) {
      debugPrint('[islamic_book_reader_settings.dart] suppressed error: $e');
    }
  }

  Future<void> updateSettings(IslamicBookReaderSettings next) async {
    state = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, jsonEncode(next.toJson()));
    } catch (e) {
      debugPrint('[islamic_book_reader_settings.dart] suppressed error: $e');
    }
  }

  Future<void> toggleRahleSpreadMode() => updateSettings(
        state.copyWith(isRahleSpreadMode: !state.isRahleSpreadMode),
      );
}

final islamicBookReaderSettingsProvider = StateNotifierProvider<
    IslamicBookReaderSettingsNotifier, IslamicBookReaderSettings>(
  (ref) => IslamicBookReaderSettingsNotifier(),
);
