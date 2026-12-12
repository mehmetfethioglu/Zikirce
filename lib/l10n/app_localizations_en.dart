// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Kilerce: Pantry, Barcode & Recipes';

  @override
  String get brandTagline => 'BARCODE • PANTRY • RECIPES';

  @override
  String get tabMealPlan => 'Meal Plan';

  @override
  String get tabPantry => 'My Pantry';

  @override
  String get tabRecipes => 'Recipes';

  @override
  String get tabScanner => 'Barcode & Scan';

  @override
  String get tabShoppingProfile => 'Shopping';

  @override
  String pantrySummaryBadge(int count, int score) {
    return '$count Items • Score $score';
  }

  @override
  String get taklitTagsisTooltip => 'Ministry Food Fraud Blacklist';

  @override
  String get expiryAlertTitle => 'Freshness Reminders';

  @override
  String get expiryAlertSubtitle =>
      'Gentle daily reminder before pantry items lose freshness';

  @override
  String get backupSuccessMessage =>
      'Pantry, recipe, and profile data backed up';

  @override
  String get restoreSuccessMessage => 'All Kilerce data restored';

  @override
  String get sharedHouseholdTitle => 'Shared Household Pantry';

  @override
  String get sharedHouseholdSubtitle =>
      'Share pantry stock and shopping lists live with family or roommates';

  @override
  String get cookingModeTitle => 'Cooking Mode';

  @override
  String get voiceEntryTooltip => 'Add items by voice';

  @override
  String get fridgePhotoScanTitle => 'Scan Fridge Photo';

  @override
  String get fridgePhotoScanSubtitle =>
      'Snap your fridge shelf and add detected foods to pantry in one tap.';

  @override
  String get monthlySavingsTitle => 'Monthly Saved Value';
}
