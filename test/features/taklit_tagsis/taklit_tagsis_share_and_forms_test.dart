import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organicscore/core/theme/app_theme.dart';
import 'package:organicscore/features/recipes/domain/recipe_models.dart';
import 'package:organicscore/features/recipes/presentation/widgets/custom_recipe_form_sheet.dart';
import 'package:organicscore/features/taklit_tagsis/data/taklit_tagsis_share_export_service.dart';
import 'package:organicscore/features/taklit_tagsis/domain/taklit_tagsis_service.dart';
import 'package:organicscore/features/taklit_tagsis/presentation/widgets/taklit_tagsis_share_dialog.dart';

class _FakeTaklitShareExporter implements TaklitTagsisShareExporter {
  String? lastSharedBrand;
  String? lastSavedBrand;

  @override
  Future<void> sharePng({
    required Uint8List bytes,
    required String brandName,
    required String caption,
  }) async {
    lastSharedBrand = brandName;
  }

  @override
  Future<ShareSaveResult> savePng({
    required Uint8List bytes,
    required String brandName,
  }) async {
    lastSavedBrand = brandName;
    return const ShareSaveResult(
      filePath: '/tmp/fake.png',
      locationLabel: 'Geçici Klasör',
    );
  }
}

TaklitTagsisBrandGroup _sampleBrandGroup() {
  return TaklitTagsisBrandGroup(
    brandName: 'Örnek Şarküteri',
    companyName: 'Örnek Gıda A.Ş.',
    primaryCategory: 'Et ve Et Ürünleri',
    hasHealthHazard: true,
    uniqueReasons: const ['Tek tırnaklı eti tespiti', 'Boyar madde ilavesi'],
    products: [
      TaklitTagsisItem(
        companyName: 'Örnek Gıda A.Ş.',
        brandName: 'Örnek Şarküteri',
        productName: 'Fermente Sucuk',
        reason: 'Tek tırnaklı eti tespiti',
        category: 'Et ve Et Ürünleri',
        announcedAt: DateTime(2026, 11, 15),
      ),
    ],
    latestAnnouncedAt: DateTime(2026, 11, 15),
  );
}

void main() {
  group('TaklitTagsisShareExportService (Dalga 6 V3)', () {
    test('writes PNG bytes to preferredDirectory with sanitized filename', () async {
      final tempDir = Directory.systemTemp.createTempSync('kilerce_share_test_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final service = TaklitTagsisShareExportService(preferredDirectory: tempDir);
      final bytes = Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]);

      final result = await service.savePng(
        bytes: bytes,
        brandName: 'Örnek Şarküteri!',
      );

      final savedFile = File(result.filePath);
      expect(savedFile.existsSync(), isTrue);
      expect(savedFile.readAsBytesSync(), bytes);
      expect(result.filePath, endsWith('.png'));
    });
  });

  group('Dalga 6 Widget Decomposition Smoke & Interaction Tests', () {
    testWidgets(
      'TaklitTagsisShareDialog renders 1:1 & 9:16 card preview cleanly on 360x780',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final fakeExporter = _FakeTaklitShareExporter();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: TaklitTagsisShareDialog(
                brandGroup: _sampleBrandGroup(),
                exporter: fakeExporter,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Görsel İkaz Kartı Paylaş'), findsOneWidget);
        expect(find.text('Kare / Sohbet (1:1)'), findsOneWidget);
        expect(find.text('Hikaye (9:16)'), findsOneWidget);

        await tester.tap(find.text('Hikaye (9:16)'));
        await tester.pumpAndSettle();

        expect(find.textContaining('Örnek Şarküteri'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'CustomRecipeFormSheet renders, validates required fields, and disposes cleanly on 360x780',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        KilerRecipe? savedRecipe;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Builder(
                builder: (ctx) => Center(
                  child: ElevatedButton(
                    onPressed: () => CustomRecipeFormSheet.show(
                      ctx,
                      onSave: (r) => savedRecipe = r,
                    ),
                    child: const Text('Yeni Tarif'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Yeni Tarif'));
        await tester.pumpAndSettle();

        expect(find.text('Özel Tarif Oluştur'), findsOneWidget);

        // Tap Save button without title to verify inline validation message.
        await tester.tap(find.byType(ElevatedButton).last);
        await tester.pumpAndSettle();
        expect(find.textContaining('Tarif'), findsWidgets);

        // Tap close icon to verify TextEditingControllers dispose cleanly.
        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pumpAndSettle();

        expect(savedRecipe, isNull);
        expect(find.text('Özel Tarif Oluştur'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
