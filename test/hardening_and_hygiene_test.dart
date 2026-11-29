import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tahrir/core/l10n/tahrir_localizations.dart';
import 'package:tahrir/features/reader/presentation/widgets/image_lightbox_modal.dart';
import 'package:tahrir/features/reader/services/native_document_restorer.dart';
import 'package:tahrir/features/reader/services/optical_mask_cache_service.dart';
import 'package:tahrir/features/subscription/domain/tahrir_entitlement_models.dart';
import 'package:tahrir/features/subscription/services/tahrir_admob_config.dart';
import 'package:tahrir/features/subscription/services/tahrir_monetization_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('Tahrir Hardening & Hygiene Tests', () {
    test('TahrirLocalizations resolves TR and EN strings accurately', () {
      const tr = TahrirLocalizations(Locale('tr'));
      const en = TahrirLocalizations(Locale('en'));

      expect(tr.navBookshelf, equals('Kitaplık'));
      expect(en.navBookshelf, equals('Library'));
      expect(tr.navSettings, equals('Ayarlar'));
      expect(en.navSettings, equals('Settings'));
      expect(tr.pageCounter(3, 12), equals('Sayfa 3/12'));
      expect(en.pageCounter(3, 12), equals('Page 3/12'));
      expect(TahrirLocalizations.delegate.isSupported(const Locale('tr')), isTrue);
      expect(TahrirLocalizations.delegate.isSupported(const Locale('en')), isTrue);
      expect(TahrirLocalizations.delegate.isSupported(const Locale('de')), isFalse);
    });

    test('TahrirAdMobConfig reports test ad unit status cleanly', () {
      expect(TahrirAdMobConfig.isUsingTestAdUnits, isTrue);
    });

    test(
        'TahrirMonetizationService rejects expired subscription restores and preserves active/lifetime restores',
        () {
      final service = TahrirMonetizationService();
      addTearDown(service.dispose);

      final now = DateTime.utc(2026, 11, 26, 12, 0);
      const base = TahrirEntitlementState(firstInstallEpochMs: 1000);

      // Expired monthly subscription from 60 days ago should NOT restore Pro
      final expiredMonthly = service.applyStoreSkuEntitlementForTest(
        current: base,
        sku: TahrirProProductCatalog.skuProMonthly,
        now: now,
        isRestore: true,
        transactionDate: now.subtract(const Duration(days: 60)),
      );
      expect(expiredMonthly, isNull);

      // Active monthly subscription from 10 days ago SHOULD restore Pro
      final activeMonthly = service.applyStoreSkuEntitlementForTest(
        current: base,
        sku: TahrirProProductCatalog.skuProMonthly,
        now: now,
        isRestore: true,
        transactionDate: now.subtract(const Duration(days: 10)),
      );
      expect(activeMonthly, isNotNull);
      expect(activeMonthly!.isSubscriptionActive(now), isTrue);

      // Lifetime SKU always restores regardless of transaction age
      final lifetimeRestore = service.applyStoreSkuEntitlementForTest(
        current: base,
        sku: TahrirProProductCatalog.skuProLifetime,
        now: now,
        isRestore: true,
        transactionDate: now.subtract(const Duration(days: 500)),
      );
      expect(lifetimeRestore, isNotNull);
      expect(lifetimeRestore!.isProLifetime, isTrue);
      expect(lifetimeRestore.isSubscriptionActive(now), isTrue);
    });

    test(
        'Clock rollback guard prevents extending expired 24h trial or Pro Pass when device clock moves backward',
        () async {
      final service = TahrirMonetizationService();
      addTearDown(service.dispose);

      final day1 = DateTime.utc(2026, 11, 20, 10, 0);
      final day3 = day1.add(const Duration(hours: 48));

      final initial = await service.loadEntitlement(now: day1);
      expect(initial.isFirst24hTrialActive(day1), isTrue);

      // Simulate user opening app on day 3 (updates lastSeenClockEpochMs high-water mark)
      final day3Loaded = await service.loadEntitlement(now: day3);
      expect(day3Loaded.lastSeenClockEpochMs, equals(day3.millisecondsSinceEpoch));
      expect(day3Loaded.isFirst24hTrialActive(day3), isFalse);

      // Even if clock is rolled back to day 1, effective clock uses high-water mark
      expect(day3Loaded.isFirst24hTrialActive(day1), isFalse);
      expect(day3Loaded.hasProAccess(day1), isFalse);
    });

    test(
        'OpticalMaskCacheService.deleteMasksForFile removes only the deleted book masks',
        () async {
      final tempDir = await Directory.systemTemp.createTemp('tahrir_mask_test_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final cache = OpticalMaskCacheService(overrideRootDir: tempDir);
      final fakePng = <int>[137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 0];
      final fakeRestoration = DocumentRestorationResult(
        width: 100,
        height: 100,
        detectedSkewDeg: 0.0,
        columnCount: 1,
        restoredPngBytes: Uint8List.fromList(fakePng),
        alphaMaskPngBytes: Uint8List.fromList(fakePng),
        lines: const [],
        wordBlobs: const [],
        usedNativeFfi: false,
      );

      await cache.putMask(
        filePath: '/books/book_a.pdf',
        pageIndex: 0,
        restoration: fakeRestoration,
      );
      await cache.putMask(
        filePath: '/books/book_a.pdf',
        pageIndex: 1,
        restoration: fakeRestoration,
      );
      await cache.putMask(
        filePath: '/books/book_b.pdf',
        pageIndex: 0,
        restoration: fakeRestoration,
      );

      final deletedCount = await cache.deleteMasksForFile('/books/book_a.pdf');
      expect(deletedCount, equals(4)); // 2 png + 2 json

      expect(
        await cache.getMask(filePath: '/books/book_a.pdf', pageIndex: 0),
        isNull,
      );
      expect(
        await cache.getMask(filePath: '/books/book_b.pdf', pageIndex: 0),
        isNotNull,
      );
    });

    testWidgets(
        'ImageLightboxModal shows graceful error placeholder when local image does not exist',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => ImageLightboxModal.show(
                  context,
                  imageSource: '/non_existent/missing_image.png',
                  caption: 'Eksik Görsel Testi',
                ),
                child: const Text('Aç'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Aç'));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.broken_image), findsOneWidget);
      expect(find.text('Görsel yüklenemedi'), findsOneWidget);
    });
  });
}
