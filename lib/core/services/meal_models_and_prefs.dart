import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MealSourceInfo {
  final String id;
  final String title;
  final String shortTitle;
  final String author;
  final String description;
  final String editionSlug;
  final String sizeLabel;
  final bool isBuiltIn;
  final bool isTransliteration;

  const MealSourceInfo({
    required this.id,
    required this.title,
    required this.shortTitle,
    required this.author,
    required this.description,
    required this.editionSlug,
    required this.sizeLabel,
    this.isBuiltIn = false,
    this.isTransliteration = false,
  });
}

class MealComparisonEntry {
  final MealSourceInfo source;
  final String text;

  const MealComparisonEntry({
    required this.source,
    required this.text,
  });
}

const List<MealSourceInfo> kMealAvailableSources = [
  MealSourceInfo(
    id: 'diyanet_vakfi_offline',
    title: 'Diyanet İşleri Başkanlığı Meâli',
    shortTitle: 'Diyanet İşleri',
    author: 'Diyanet İşleri Başkanlığı (Yerleşik)',
    description: 'Uygulama içinde yerleşik gelen resmî Kur\'ân-ı Kerîm meâli.',
    editionSlug: 'builtin',
    sizeLabel: 'Yerleşik',
    isBuiltIn: true,
  ),
  MealSourceInfo(
    id: 'elmalili_sade',
    title: 'Elmalılı Hamdi Yazır (Sadeleştirilmiş)',
    shortTitle: 'Elmalılı (Sade)',
    author: 'Elmalılı M. Hamdi Yazır (Kamu Malı Klasik)',
    description:
        'Hak Dini Kur\'an Dili meâlinin günümüz Türkçesine sadeleştirilmiş akıcı metni.',
    editionSlug: 'tur-elmallsadelesti',
    sizeLabel: '0.4 MB',
  ),
  MealSourceInfo(
    id: 'elmalili_orijinal',
    title: 'Elmalılı Hamdi Yazır (Orijinal Metin)',
    shortTitle: 'Elmalılı (Orijinal)',
    author: 'Elmalılı M. Hamdi Yazır (1878–1942)',
    description: 'Cumhuriyet dönemi tefsir ve meâl klasiğinin özgün edebi üslubu.',
    editionSlug: 'tur-elmalilihamdiya',
    sizeLabel: '0.4 MB',
  ),
  MealSourceInfo(
    id: 'cantay',
    title: 'Hasan Basri Çantay Meâli',
    shortTitle: 'H. Basri Çantay',
    author: 'Hasan Basri Çantay (1887–1964)',
    description:
        'Kur\'ân-ı Hakîm ve Meâl-i Kerîm; klasik ilmî sadakati yüksek meâl çalışması.',
    editionSlug: 'tur-hasanbasricanta',
    sizeLabel: '0.5 MB',
  ),
  MealSourceInfo(
    id: 'diyanet_vakfi',
    title: 'Türkiye Diyanet Vakfı Meâli',
    shortTitle: 'Diyanet Vakfı',
    author: 'TDV İslâm Araştırmaları Heyeti',
    description:
        'Akademik heyet tarafından hazırlanan açık ve anlaşılır Türkçe meâl.',
    editionSlug: 'tur-diyanetvakfi',
    sizeLabel: '0.4 MB',
  ),
  MealSourceInfo(
    id: 'ali_fikri_yavuz',
    title: 'Ali Fikri Yavuz Meâli',
    shortTitle: 'Ali Fikri Yavuz',
    author: 'Ali Fikri Yavuz (1902–1981)',
    description:
        'Klasik fıkıh ve tefsir geleneğine bağlı veciz Kur\'ân-ı Kerîm meâli.',
    editionSlug: 'tur-alifikriyavuz',
    sizeLabel: '0.5 MB',
  ),
  MealSourceInfo(
    id: 'suat_yildirim',
    title: 'Suat Yıldırım Meâli',
    shortTitle: 'Suat Yıldırım',
    author: 'Prof. Dr. Suat Yıldırım',
    description:
        'Çağdaş Türkçe akıcılığıyla hazırlanmış açıklamalı meâl metni.',
    editionSlug: 'tur-suatyildirim',
    sizeLabel: '0.5 MB',
  ),
];

const MealSourceInfo kMealTransliterationSource = MealSourceInfo(
  id: 'transliteration',
  title: 'Türkçe Okunuş (Latin Transkripsiyon)',
  shortTitle: 'Türkçe Okunuş',
  author: 'Latin Harfli Telaffuz Rehberi',
  description: 'Âyetlerin Latin harfleriyle yaklaşık okunuşunu satır altında gösterir.',
  editionSlug: 'tur-latinalphabet',
  sizeLabel: '0.4 MB',
  isTransliteration: true,
);

final isMealComparisonEnabledProvider = StateProvider<bool>((ref) => false);

/// 'card' (Detaylı Âyet Kartları) veya 'book' (Akıcı Kitap Okuma Modu)
class MealLayoutStyleNotifier extends StateNotifier<String> {
  static const _prefKey = 'kuran_meal_layout_style';

  MealLayoutStyleNotifier() : super('card') {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getString(_prefKey) ?? 'card';
  }

  Future<void> setStyle(String style) async {
    state = style;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, style);
  }
}

final mealLayoutStyleProvider =
    StateNotifierProvider<MealLayoutStyleNotifier, String>(
  (ref) => MealLayoutStyleNotifier(),
);

class KuranFontSettings {
  final double arabicFontSize;
  final double mealFontSize;
  final double lineHeight;

  const KuranFontSettings({
    this.arabicFontSize = 26.0,
    this.mealFontSize = 16.0,
    this.lineHeight = 1.65,
  });

  KuranFontSettings copyWith({
    double? arabicFontSize,
    double? mealFontSize,
    double? lineHeight,
  }) {
    return KuranFontSettings(
      arabicFontSize: arabicFontSize ?? this.arabicFontSize,
      mealFontSize: mealFontSize ?? this.mealFontSize,
      lineHeight: lineHeight ?? this.lineHeight,
    );
  }
}

class KuranFontSettingsNotifier extends StateNotifier<KuranFontSettings> {
  static const _arKey = 'kuran_arabic_font_size';
  static const _mealKey = 'kuran_meal_font_size';
  static const _lhKey = 'kuran_line_height';

  KuranFontSettingsNotifier() : super(const KuranFontSettings()) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = KuranFontSettings(
      arabicFontSize: prefs.getDouble(_arKey) ?? 26.0,
      mealFontSize: prefs.getDouble(_mealKey) ?? 16.0,
      lineHeight: prefs.getDouble(_lhKey) ?? 1.65,
    );
  }

  Future<void> setArabicFontSize(double size) async {
    final clamped = size.clamp(18.0, 64.0);
    state = state.copyWith(arabicFontSize: clamped);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_arKey, clamped);
  }

  Future<void> setMealFontSize(double size) async {
    final clamped = size.clamp(13.0, 36.0);
    state = state.copyWith(mealFontSize: clamped);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_mealKey, clamped);
  }

  Future<void> setLineHeight(double lh) async {
    final clamped = lh.clamp(1.25, 2.60);
    state = state.copyWith(lineHeight: clamped);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_lhKey, clamped);
  }
}

final kuranFontSettingsProvider =
    StateNotifierProvider<KuranFontSettingsNotifier, KuranFontSettings>(
  (ref) => KuranFontSettingsNotifier(),
);
