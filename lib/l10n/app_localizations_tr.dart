// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appTitle => 'Kilerce: Barkod, Dolap & Tarif';

  @override
  String get brandTagline => 'BARKOD • DOLAP • TARİF';

  @override
  String get tabMealPlan => 'Yemek Listem';

  @override
  String get tabPantry => 'Kilerim';

  @override
  String get tabRecipes => 'Tarifler';

  @override
  String get tabScanner => 'Barkod & Analiz';

  @override
  String get tabShoppingProfile => 'Alışveriş';

  @override
  String pantrySummaryBadge(int count, int score) {
    return '$count Ürün • Skor $score';
  }

  @override
  String get taklitTagsisTooltip => 'Bakanlık Taklit & Tağşiş Listesi';

  @override
  String get expiryAlertTitle => 'Tazelik Hatırlatıcısı';

  @override
  String get expiryAlertSubtitle =>
      'Dolaptaki ürünler tazeliğini kaybetmeden günlük nazik hatırlatma';

  @override
  String get backupSuccessMessage =>
      'Kiler, tarif ve profil verileri yedeklendi';

  @override
  String get restoreSuccessMessage => 'Tüm Kilerce verileri geri yüklendi';

  @override
  String get sharedHouseholdTitle => 'Ortak Ev Kileri';

  @override
  String get sharedHouseholdSubtitle =>
      'Aile veya ev arkadaşlarınla dolabı ve alışveriş listesini canlı paylaş';

  @override
  String get cookingModeTitle => 'Pişirme Modu';

  @override
  String get voiceEntryTooltip => 'Sesle ürün ekle';

  @override
  String get fridgePhotoScanTitle => 'Buzdolabı Fotoğrafıyla Ekle';

  @override
  String get fridgePhotoScanSubtitle =>
      'Dolap fotoğrafını çek, içindekileri tek dokunuşla kilere ekleyelim.';

  @override
  String get monthlySavingsTitle => 'Aylık Kurtarılan Değer';
}
