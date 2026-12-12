import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organicscore/core/theme/app_theme.dart';
import 'package:organicscore/features/crowdsource/presentation/widgets/crowdsource_contribution_sheet.dart';
import 'package:organicscore/l10n/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Crowdsource Decomposition & TR/EN/DE L10n Tests', () {
    testWidgets('CrowdsourceContributionSheet renders cleanly on 360x780', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: CrowdsourceContributionSheet(
              prefilledProductName: 'Doğal Zeytinyağı',
              prefilledBrand: 'Ege Çiftliği',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Topluluk Veri Katkısı & Ürün Ekle'), findsOneWidget);
      expect(find.text('Barkod Çek'), findsOneWidget);
      expect(find.text('Ambalaj Önü Çek'), findsOneWidget);
      expect(find.text('İçindekiler Çek'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('AppLocalizations supports TR, EN, and DE with Faz 3 keys', () {
      final tr = lookupAppLocalizations(const Locale('tr'));
      final en = lookupAppLocalizations(const Locale('en'));
      final de = lookupAppLocalizations(const Locale('de'));

      expect(AppLocalizations.supportedLocales.map((l) => l.languageCode), containsAll(['tr', 'en', 'de']));
      expect(tr.sharedHouseholdTitle, 'Ortak Ev Kileri');
      expect(en.sharedHouseholdTitle, 'Shared Household Pantry');
      expect(de.sharedHouseholdTitle, 'Gemeinsamer Haushaltsvorrat');

      expect(tr.fridgePhotoScanTitle, 'Buzdolabı Fotoğrafıyla Ekle');
      expect(en.fridgePhotoScanTitle, 'Scan Fridge Photo');
      expect(de.fridgePhotoScanTitle, 'Kühlschrank-Foto scannen');
    });
  });
}
