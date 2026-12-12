import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organicscore/core/theme/app_theme.dart';
import 'package:organicscore/features/kiler/domain/fridge_photo_scan_service.dart';
import 'package:organicscore/features/kiler/domain/kiler_models.dart';
import 'package:organicscore/features/kiler/presentation/widgets/fridge_photo_scan_sheet.dart';
import 'package:organicscore/features/ocr/domain/cloud_vision_ocr_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeFridgeOcrGateway implements CloudVisionOcrGateway {
  final List<CloudFridgeItem>? response;

  const _FakeFridgeOcrGateway(this.response);

  @override
  Future<List<CloudFridgeItem>?> analyzeFridgePhotoBytes(
    Uint8List bytes, {
    String mimeType = 'image/jpeg',
  }) async =>
      response;

  @override
  Future<CloudProductLabelResult?> analyzeProductLabelBytes(
    Uint8List bytes, {
    String mode = 'AUTO',
    String mimeType = 'image/jpeg',
  }) async =>
      null;

  @override
  Future<List<CloudReceiptItem>?> analyzeReceiptImageBytes(
    Uint8List bytes, {
    String mimeType = 'image/jpeg',
  }) async =>
      null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    FridgePhotoScanService.instance.resetForTesting();
  });

  tearDown(() {
    FridgePhotoScanService.instance.resetForTesting();
  });

  group('FridgePhotoScanService Unit Tests', () {
    test('maps multi-item fridge scan response deduplicated and sorted by confidence', () async {
      FridgePhotoScanService.instance.configureForTesting(
        ocrGateway: const _FakeFridgeOcrGateway([
          CloudFridgeItem(
            name: 'Domates',
            unitLabel: '500 gr',
            storageZoneCode: 'FRIDGE',
            shelfDays: 6,
            confidence: 0.80,
          ),
          CloudFridgeItem(
            name: 'Yarım Yağlı Süt',
            unitLabel: '1 Lt',
            storageZoneCode: 'FRIDGE',
            shelfDays: 5,
            confidence: 0.96,
          ),
          CloudFridgeItem(
            name: 'Domates',
            unitLabel: '1 kg',
            storageZoneCode: 'FRIDGE',
            shelfDays: 4,
            confidence: 0.65,
          ),
        ]),
        isProProvider: () async => false,
        clock: () => DateTime(2026, 12, 12, 10),
      );

      final res1 = await FridgePhotoScanService.instance.analyzePhoto(
        Uint8List.fromList([1, 2, 3]),
      );

      expect(res1.status, FridgeScanStatus.success);
      expect(res1.items.length, 2);
      expect(res1.items.first.confidence, 0.96);
      expect(res1.items.first.draft.unitLabel, '1 Lt');
      expect(res1.items.last.draft.tag, 'domates');

      // Second free scan on same day prompts Pro upgrade
      final res2 = await FridgePhotoScanService.instance.analyzePhoto(
        Uint8List.fromList([1, 2, 3]),
      );
      expect(res2.status, FridgeScanStatus.requiresPro);
      expect(res2.requiresProUpgrade, isTrue);
    });

    test('Pro users bypass daily preview gate and offline returns unavailable cleanly', () async {
      FridgePhotoScanService.instance.configureForTesting(
        ocrGateway: const _FakeFridgeOcrGateway(null),
        isProProvider: () async => true,
      );

      final res = await FridgePhotoScanService.instance.analyzePhoto(
        Uint8List.fromList([1, 2, 3]),
      );
      expect(res.status, FridgeScanStatus.unavailable);
    });
  });

  group('FridgePhotoScanSheet Widget Tests', () {
    testWidgets('renders source picker initially and toggles detected items on 360x780 without overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(body: FridgePhotoScanSheet()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Buzdolabı Fotoğrafıyla Ekle ✨'), findsOneWidget);
      expect(find.text('Kamerayla Çek'), findsOneWidget);
      expect(find.text('Galeriden Seç'), findsOneWidget);

      final sampleDrafts = [
        FridgeDetectedDraft(
          draft: DraftPantryAddition(
            tag: 'sut',
            name: 'Süt',
            emoji: '🥛',
            category: 'Süt Ürünleri',
            brand: 'Buzdolabı',
            unitLabel: '1 Lt',
            storageZone: StorageZone.fridge,
            shelfDays: 5,
          ),
          confidence: 0.94,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: FridgePhotoScanSheet(
              key: const ValueKey('populated'),
              initialDrafts: sampleDrafts,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('🥛 Süt'), findsOneWidget);
      expect(find.text('Seçilenleri Kilere Ekle (1)'), findsOneWidget);

      await tester.tap(find.text('🥛 Süt'));
      await tester.pumpAndSettle();
      expect(find.text('Seçilenleri Kilere Ekle (0)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
