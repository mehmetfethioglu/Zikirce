import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organicscore/core/theme/app_theme.dart';
import 'package:organicscore/features/kiler/domain/kiler_models.dart';
import 'package:organicscore/features/kiler/domain/waste_savings_service.dart';
import 'package:organicscore/features/kiler/presentation/widgets/monthly_savings_card.dart';
import 'package:organicscore/features/onboarding/presentation/widgets/interactive_starter_pantry_slide.dart';
import 'package:organicscore/features/recipes/data/kilerce_recipe_catalog.dart';
import 'package:organicscore/features/recipes/domain/recipe_recommendation_engine.dart';
import 'package:shared_preferences/shared_preferences.dart';

PantryItem _buildItem({
  required int id,
  required String name,
  required String tag,
  required String category,
  required int daysRemaining,
  int ageDays = 1,
  QuantityLevel level = QuantityLevel.full,
  StorageZone zone = StorageZone.fridge,
  DateTime? referenceNow,
}) {
  final DateTime now = referenceNow ?? DateTime(2026, 12, 12, 9, 0);
  final int nowMs = now.millisecondsSinceEpoch;
  return PantryItem(
    id: id,
    name: name,
    normalizedTag: tag,
    brand: 'Ev',
    category: category,
    storageZone: zone,
    quantityLevel: level,
    unitLabel: '1 Adet',
    healthScore: 92,
    addedAt: nowMs - (ageDays * 86400000),
    expiresAt: nowMs + (daysRemaining * 86400000),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    RecipeRecommendationEngine.registerCatalog(kilerceMasterRecipes);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    PantryItem.clock = () => DateTime(2026, 12, 12, 9, 0);
    WasteSavingsService.instance.resetForTesting(
      now: DateTime(2026, 12, 12, 9, 0),
    );
  });

  tearDown(() {
    PantryItem.clock = DateTime.now;
  });

  group('WasteSavingsService & MonthlySavingsCard Tests', () {
    test('estimateItemValueTl scales by tag/category and quantity with 25 TL floor', () {
      final fullMeat = _buildItem(
        id: 1,
        name: 'Dana Kıyma',
        tag: 'kiyma',
        category: 'Et, Tavuk & Yumurta',
        daysRemaining: 2,
      );
      final halfMeat = fullMeat.copyWith(quantityLevel: QuantityLevel.half);
      final lowTomato = _buildItem(
        id: 2,
        name: 'Domates',
        tag: 'domates',
        category: 'Sebze & Meyve',
        daysRemaining: 1,
        level: QuantityLevel.low,
      );

      expect(WasteSavingsService.estimateItemValueTl(fullMeat), 220);
      expect(WasteSavingsService.estimateItemValueTl(halfMeat), 121);
      expect(WasteSavingsService.estimateItemValueTl(lowTomato), 25);
    });

    test('recordRescuedItem skips fresh items, persists rescued items, caps names, and rolls month', () async {
      final decDate = DateTime(2026, 12, 12, 9, 0);
      final freshItem = _buildItem(
        id: 1,
        name: 'Kuru Fasulye',
        tag: 'kuru_fasulye',
        category: 'Bakliyat & Tahıl',
        daysRemaining: 30,
        zone: StorageZone.pantry,
      );
      expect(
        await WasteSavingsService.instance.recordRescuedItem(
          freshItem,
          now: decDate,
        ),
        0,
      );
      expect(WasteSavingsService.instance.value.rescuedItemCount, 0);

      final items = [
        _buildItem(
          id: 2,
          name: 'Süt',
          tag: 'sut',
          category: 'Süt & Kahvaltılık',
          daysRemaining: 1,
        ),
        _buildItem(
          id: 3,
          name: 'Ispanak',
          tag: 'ispanak',
          category: 'Sebze & Meyve',
          daysRemaining: 2,
        ),
        _buildItem(
          id: 4,
          name: 'Dana Kıyma',
          tag: 'kiyma',
          category: 'Et, Tavuk & Yumurta',
          daysRemaining: 0,
        ),
        _buildItem(
          id: 5,
          name: 'Kaşar',
          tag: 'kasar',
          category: 'Süt & Kahvaltılık',
          daysRemaining: 10,
          ageDays: 6,
        ),
        _buildItem(
          id: 6,
          name: 'Yoğurt',
          tag: 'yogurt',
          category: 'Süt & Kahvaltılık',
          daysRemaining: 2,
        ),
        _buildItem(
          id: 7,
          name: 'Domates',
          tag: 'domates',
          category: 'Sebze & Meyve',
          daysRemaining: 1,
        ),
      ];

      final added = await WasteSavingsService.instance.recordRescuedItems(
        items,
        now: decDate,
      );
      expect(added, greaterThan(500));
      expect(WasteSavingsService.instance.value.rescuedItemCount, 6);
      expect(WasteSavingsService.instance.value.recentRescuedNames.length, 5);
      expect(
        WasteSavingsService.instance.buildShareSummary(),
        contains('₺${WasteSavingsService.instance.value.totalSavedTl}'),
      );

      // Persists across reload
      WasteSavingsService.instance.resetForTesting(now: decDate);
      await WasteSavingsService.instance.loadCurrentMonth(now: decDate);
      expect(WasteSavingsService.instance.value.rescuedItemCount, 6);

      // New month starts fresh
      final janDate = DateTime(2027, 1, 2, 9, 0);
      await WasteSavingsService.instance.recordRescuedItem(
        items.first,
        now: janDate,
      );
      expect(WasteSavingsService.instance.value.monthKey, '2027-01');
      expect(WasteSavingsService.instance.value.rescuedItemCount, 1);
    });

    testWidgets('MonthlySavingsCard updates reactively on 360x780 without overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: MonthlySavingsCard(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('İsraf Kurtarma Sayacın Hazır 🌿'), findsOneWidget);

      await WasteSavingsService.instance.recordRescuedItem(
        _buildItem(
          id: 10,
          name: 'Zeytinyağı',
          tag: 'zeytinyagi',
          category: 'Sos, Yağ & Baharat',
          daysRemaining: 1,
        ),
        now: DateTime(2026, 12, 12, 9, 0),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bu Ay Tahmini ~₺260 Tasarruf'), findsOneWidget);
      expect(find.text('✓ Zeytinyağı'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('InteractiveStarterPantrySlide Widget Tests', () {
    testWidgets('renders starter staples, updates live recipe count, and saves selected drafts on 360x780', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      List<DraftPantryAddition>? capturedDrafts;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: InteractiveStarterPantrySlide(
              onSaveDrafts: (drafts) async {
                capturedDrafts = drafts;
                return drafts.length;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Evinde Şu An Hangileri Var?'), findsOneWidget);
      expect(find.text('Seçilen 5 Ürünü Kilere Ekle'), findsOneWidget);

      await tester.tap(find.text('Hepsini Seç'));
      await tester.pumpAndSettle();
      expect(find.textContaining('tarif hazır!'), findsOneWidget);

      final saveButton = find.widgetWithText(
        ElevatedButton,
        'Seçilen ${MarketSourceRegistry.starterHomeTemplates().length} Ürünü Kilere Ekle',
      );
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(capturedDrafts, isNotNull);
      expect(
        capturedDrafts!.length,
        MarketSourceRegistry.starterHomeTemplates().length,
      );
      expect(
        find.widgetWithText(
          ElevatedButton,
          '✓ ${capturedDrafts!.length} ürün kilerine eklendi!',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
