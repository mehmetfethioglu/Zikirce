import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('tr'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kilerce: Barkod, Dolap & Tarif'**
  String get appTitle;

  /// No description provided for @brandTagline.
  ///
  /// In tr, this message translates to:
  /// **'BARKOD • DOLAP • TARİF'**
  String get brandTagline;

  /// No description provided for @tabMealPlan.
  ///
  /// In tr, this message translates to:
  /// **'Yemek Listem'**
  String get tabMealPlan;

  /// No description provided for @tabPantry.
  ///
  /// In tr, this message translates to:
  /// **'Kilerim'**
  String get tabPantry;

  /// No description provided for @tabRecipes.
  ///
  /// In tr, this message translates to:
  /// **'Tarifler'**
  String get tabRecipes;

  /// No description provided for @tabScanner.
  ///
  /// In tr, this message translates to:
  /// **'Barkod & Analiz'**
  String get tabScanner;

  /// No description provided for @tabShoppingProfile.
  ///
  /// In tr, this message translates to:
  /// **'Alışveriş'**
  String get tabShoppingProfile;

  /// No description provided for @pantrySummaryBadge.
  ///
  /// In tr, this message translates to:
  /// **'{count} Ürün • Skor {score}'**
  String pantrySummaryBadge(int count, int score);

  /// No description provided for @taklitTagsisTooltip.
  ///
  /// In tr, this message translates to:
  /// **'Bakanlık Taklit & Tağşiş Listesi'**
  String get taklitTagsisTooltip;

  /// No description provided for @expiryAlertTitle.
  ///
  /// In tr, this message translates to:
  /// **'Tazelik Hatırlatıcısı'**
  String get expiryAlertTitle;

  /// No description provided for @expiryAlertSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Dolaptaki ürünler tazeliğini kaybetmeden günlük nazik hatırlatma'**
  String get expiryAlertSubtitle;

  /// No description provided for @backupSuccessMessage.
  ///
  /// In tr, this message translates to:
  /// **'Kiler, tarif ve profil verileri yedeklendi'**
  String get backupSuccessMessage;

  /// No description provided for @restoreSuccessMessage.
  ///
  /// In tr, this message translates to:
  /// **'Tüm Kilerce verileri geri yüklendi'**
  String get restoreSuccessMessage;

  /// No description provided for @sharedHouseholdTitle.
  ///
  /// In tr, this message translates to:
  /// **'Ortak Ev Kileri'**
  String get sharedHouseholdTitle;

  /// No description provided for @sharedHouseholdSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Aile veya ev arkadaşlarınla dolabı ve alışveriş listesini canlı paylaş'**
  String get sharedHouseholdSubtitle;

  /// No description provided for @cookingModeTitle.
  ///
  /// In tr, this message translates to:
  /// **'Pişirme Modu'**
  String get cookingModeTitle;

  /// No description provided for @voiceEntryTooltip.
  ///
  /// In tr, this message translates to:
  /// **'Sesle ürün ekle'**
  String get voiceEntryTooltip;

  /// No description provided for @fridgePhotoScanTitle.
  ///
  /// In tr, this message translates to:
  /// **'Buzdolabı Fotoğrafıyla Ekle'**
  String get fridgePhotoScanTitle;

  /// No description provided for @fridgePhotoScanSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Dolap fotoğrafını çek, içindekileri tek dokunuşla kilere ekleyelim.'**
  String get fridgePhotoScanSubtitle;

  /// No description provided for @monthlySavingsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Aylık Kurtarılan Değer'**
  String get monthlySavingsTitle;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
