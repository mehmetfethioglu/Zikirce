import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/services/quran_page_repository.dart';

final currentMushafPageProvider = StateProvider<int>((ref) => 1);

class QuranFontNotifier extends StateNotifier<String> {
  static const _key = 'quran_font_family';

  QuranFontNotifier() : super('AmasyaAbay') {
    _loadFont();
  }

  Future<void> _loadFont() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    if (saved != null && saved.isNotEmpty) {
      state = saved;
    }
  }

  Future<void> setFont(String font) async {
    state = font;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, font);
  }
}

final quranFontFamilyProvider =
    StateNotifierProvider<QuranFontNotifier, String>((ref) {
  return QuranFontNotifier();
});

/// Global Arabic font family provider across the entire application.
final arabicFontFamilyProvider = quranFontFamilyProvider;

class QuranFontSizeNotifier extends StateNotifier<double> {
  static const _key = 'quran_font_size';

  QuranFontSizeNotifier() : super(34.0) {
    _loadSize();
  }

  Future<void> _loadSize() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getDouble(_key);
    if (saved != null && saved >= 14 && saved <= 72) {
      state = saved;
    }
  }

  Future<void> setFontSize(double size) async {
    state = size;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_key, size);
  }
}

final quranFontSizeProvider =
    StateNotifierProvider<QuranFontSizeNotifier, double>((ref) {
  return QuranFontSizeNotifier();
});

class QuranLineHeightNotifier extends StateNotifier<double> {
  static const _key = 'quran_line_height';

  QuranLineHeightNotifier() : super(2.0) {
    _loadLineHeight();
  }

  Future<void> _loadLineHeight() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getDouble(_key);
    if (saved != null && saved >= 1.4 && saved <= 3.2) {
      state = saved;
    }
  }

  Future<void> setLineHeight(double height) async {
    state = height;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_key, height);
  }
}

final quranLineHeightProvider =
    StateNotifierProvider<QuranLineHeightNotifier, double>((ref) {
  return QuranLineHeightNotifier();
});

class HighlightDivineWordsNotifier extends StateNotifier<bool> {
  static const _key = 'highlight_divine_words';

  HighlightDivineWordsNotifier() : super(true) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getBool(_key);
    if (saved != null) {
      state = saved;
    }
  }

  Future<void> toggle() => setEnabled(!state);

  Future<void> setEnabled(bool enabled) async {
    state = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, enabled);
  }
}

final highlightDivineWordsProvider =
    StateNotifierProvider<HighlightDivineWordsNotifier, bool>((ref) {
  return HighlightDivineWordsNotifier();
});

final quranPageDataProvider =
    FutureProvider.family<QuranPageData, int>((ref, pageNumber) {
  return QuranPageRepository.getPage(pageNumber);
});
