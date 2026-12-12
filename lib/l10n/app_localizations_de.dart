// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Kilerce: Vorrat, Barcode & Rezepte';

  @override
  String get brandTagline => 'BARCODE • VORRAT • REZEPTE';

  @override
  String get tabMealPlan => 'Essensplan';

  @override
  String get tabPantry => 'Mein Vorrat';

  @override
  String get tabRecipes => 'Rezepte';

  @override
  String get tabScanner => 'Barcode & Analyse';

  @override
  String get tabShoppingProfile => 'Einkauf';

  @override
  String pantrySummaryBadge(int count, int score) {
    return '$count Artikel • Wert $score';
  }

  @override
  String get taklitTagsisTooltip => 'Offizielle Lebensmittelwarnungen';

  @override
  String get expiryAlertTitle => 'Frische-Erinnerung';

  @override
  String get expiryAlertSubtitle =>
      'Freundliche tägliche Erinnerung vor Ablauf der Frische';

  @override
  String get backupSuccessMessage =>
      'Vorrats-, Rezept- und Profildaten gesichert';

  @override
  String get restoreSuccessMessage => 'Alle Kilerce-Daten wiederhergestellt';

  @override
  String get sharedHouseholdTitle => 'Gemeinsamer Haushaltsvorrat';

  @override
  String get sharedHouseholdSubtitle =>
      'Vorrat und Einkaufsliste live mit Familie oder WG teilen';

  @override
  String get cookingModeTitle => 'Kochmodus';

  @override
  String get voiceEntryTooltip => 'Artikel per Sprache hinzufügen';

  @override
  String get fridgePhotoScanTitle => 'Kühlschrank-Foto scannen';

  @override
  String get fridgePhotoScanSubtitle =>
      'Kühlschrank fotografieren und erkannte Lebensmittel direkt speichern.';

  @override
  String get monthlySavingsTitle => 'Monatlich geretteter Wert';
}
