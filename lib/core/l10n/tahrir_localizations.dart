import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/app_preferences.dart';

/// Persists the user's explicit language preference (`null` = system locale).
class AppLocaleNotifier extends StateNotifier<Locale?> {
  static const String localePrefsKey = 'tahrir_app_locale';
  final AppPreferences _appPrefs;

  AppLocaleNotifier(this._appPrefs) : super(null) {
    _load();
  }

  Future<void> _load() async {
    try {
      final code = await _appPrefs.getString(localePrefsKey);
      if (code == 'tr' || code == 'en') {
        state = Locale(code!);
      }
    } catch (e) {
      debugPrint('AppLocaleNotifier._load error: $e');
    }
  }

  Future<void> setLocale(Locale? locale) async {
    state = locale;
    if (locale == null) {
      await _appPrefs.remove(localePrefsKey);
    } else {
      await _appPrefs.setString(localePrefsKey, locale.languageCode);
    }
  }
}

final appLocaleProvider =
    StateNotifierProvider<AppLocaleNotifier, Locale?>((ref) {
  return AppLocaleNotifier(ref.watch(appPreferencesProvider));
});

/// Bilingual (TR / EN) localization strings for Tahrir.
class TahrirLocalizations {
  final Locale locale;

  const TahrirLocalizations(this.locale);

  static const LocalizationsDelegate<TahrirLocalizations> delegate =
      _TahrirLocalizationsDelegate();

  static const List<Locale> supportedLocales = [
    Locale('tr'),
    Locale('en'),
  ];

  static TahrirLocalizations of(BuildContext context) {
    return Localizations.of<TahrirLocalizations>(
          context,
          TahrirLocalizations,
        ) ??
        const TahrirLocalizations(Locale('tr'));
  }

  bool get isEnglish => locale.languageCode == 'en';

  String get appTitle => 'Tahrir';

  // Bottom navigation labels
  String get navBookshelf => isEnglish ? 'Library' : 'Kitaplık';
  String get navSpeedReading => isEnglish ? 'Speed Read' : 'Hızlı Okuma';
  String get navNotes => isEnglish ? 'Notes' : 'Notlar';
  String get navInsights => isEnglish ? 'Insights' : 'İstatistik';
  String get navSettings => isEnglish ? 'Settings' : 'Ayarlar';

  // Common actions & settings
  String get addBook => isEnglish ? 'Add Book' : 'Kitap Ekle';
  String get languageTitle => isEnglish ? 'App Language' : 'Uygulama Dili';
  String get languageSystem => isEnglish ? 'System Default' : 'Sistem Dili';
  String get languageTurkish => 'Türkçe';
  String get languageEnglish => 'English';

  // Reader view modes & navigation
  String get modeReflow => isEnglish ? 'Reflow' : 'Akış';
  String get modeOptical => isEnglish ? 'Print' : 'Baskı';
  String get modePdf => 'PDF';
  String get previousPage => isEnglish ? 'Previous Page' : 'Önceki Sayfa';
  String get nextPage => isEnglish ? 'Next Page' : 'Sonraki Sayfa';
  String pageCounter(int current, int total) =>
      isEnglish ? 'Page $current/$total' : 'Sayfa $current/$total';
  String get pageFootnotesHeading =>
      isEnglish ? 'PAGE FOOTNOTES' : 'SAYFA DİPNOTLARI';
  String get originalPdfView =>
      isEnglish ? 'Original PDF View' : 'Orijinal PDF Görünümü';
  String get saveNote => isEnglish ? 'Save Note' : 'Notu Kaydet';
}

class _TahrirLocalizationsDelegate
    extends LocalizationsDelegate<TahrirLocalizations> {
  const _TahrirLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'tr' || locale.languageCode == 'en';

  @override
  Future<TahrirLocalizations> load(Locale locale) {
    return SynchronousFuture<TahrirLocalizations>(TahrirLocalizations(locale));
  }

  @override
  bool shouldReload(_TahrirLocalizationsDelegate old) => false;
}
