import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organicscore/features/monetization/domain/ad_frequency_policy.dart';
import 'package:organicscore/features/monetization/domain/subscription_service.dart';
import 'package:organicscore/features/monetization/presentation/paywall_screen.dart';
import 'package:organicscore/features/recipes/domain/recipe_models.dart';
import 'package:organicscore/features/recipes/presentation/recipe_detail_screen.dart';
import 'package:organicscore/features/recipes/presentation/widgets/recipe_detail_banner_ad.dart';
import 'package:shared_preferences/shared_preferences.dart';

EvaluatedRecipeMatch _sampleRecipeMatch({bool isCustom = false}) {
  final recipe = KilerRecipe(
    id: isCustom ? 'custom_test_1' : 'builtin_test_1',
    title: 'Zeytinyağlı Enginar',
    subtitle: 'Bahar sebzeli hafif Ege tarifi',
    emoji: '🥗',
    category: 'Zeytinyağlı',
    prepMinutes: 15,
    cookMinutes: 25,
    calories: 240,
    proteinGrams: 7,
    baseHealthScore: 92,
    requiredTags: const ['enginar', 'zeytinyagi'],
    ingredients: const [
      RecipeIngredient(tag: 'enginar', name: 'Enginar', amount: 4, unit: 'Adet'),
      RecipeIngredient(tag: 'zeytinyagi', name: 'Sızma Zeytinyağı', amount: 3, unit: 'Yemek Kaşığı'),
    ],
    steps: const [
      'Enginarları limonlu suda temizleyin.',
      'Zeytinyağı ve sebzelerle kısık ateşte pişirin.',
    ],
    chefTip: 'Dereotu ile soğuk servis yapın.',
    isCustom: isCustom,
  );
  return EvaluatedRecipeMatch(
    recipe: recipe,
    matchedRequiredTags: const ['enginar', 'zeytinyagi'],
    missingRequiredTags: const [],
    matchedOptionalTags: const [],
    expiringIngredientsUsed: const [],
    combinedHealthScore: 92,
    profileWarnings: const [],
  );
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  group('AdFrequencyPolicy pacing & bypass', () {
    test('skips first 2 grace opens, fires every 3rd open with 120s cooldown & session cap 6', () {
      DateTime now = DateTime(2026, 12, 8, 12, 0);
      final policy = AdFrequencyPolicy(nowProvider: () => now);

      expect(policy.shouldShowForRecipeDetail(isAdFree: false, isCustomRecipe: false), isFalse);
      expect(policy.shouldShowForRecipeDetail(isAdFree: false, isCustomRecipe: false), isFalse);
      expect(policy.shouldShowForRecipeDetail(isAdFree: false, isCustomRecipe: false), isFalse);
      expect(policy.shouldShowForRecipeDetail(isAdFree: false, isCustomRecipe: false), isFalse);
      expect(policy.shouldShowForRecipeDetail(isAdFree: false, isCustomRecipe: false), isTrue);

      policy.markInterstitialShown();
      expect(policy.sessionInterstitialsShown, 1);

      // Scan milestone at 5 is blocked inside global 120s cooldown
      now = now.add(const Duration(seconds: 60));
      expect(policy.shouldShowForScan(isAdFree: false, totalScans: 5), isFalse);

      // After cooldown, scan milestone at 10 triggers
      now = now.add(const Duration(seconds: 70));
      expect(policy.shouldShowForScan(isAdFree: false, totalScans: 10), isTrue);
      policy.markInterstitialShown();

      // Fill remaining session cap (2..6)
      for (int i = 0; i < 4; i++) {
        now = now.add(const Duration(seconds: 125));
        expect(policy.shouldShowForScan(isAdFree: false, totalScans: (i + 3) * 5), isTrue);
        policy.markInterstitialShown();
      }
      expect(policy.sessionInterstitialsShown, AdFrequencyPolicy.maxInterstitialsPerSession);

      // 7th attempt after cooldown is still blocked by session cap
      now = now.add(const Duration(seconds: 125));
      expect(policy.shouldShowForScan(isAdFree: false, totalScans: 50), isFalse);
    });

    test('bypasses custom recipes and Pro/ad-free users without incrementing opens', () {
      final policy = AdFrequencyPolicy();
      expect(policy.shouldShowForRecipeDetail(isAdFree: true, isCustomRecipe: false), isFalse);
      expect(policy.shouldShowForRecipeDetail(isAdFree: false, isCustomRecipe: true), isFalse);
      expect(policy.recipeDetailOpens, 0);
    });
  });

  group('SubscriptionService quick ad-free & tester guard', () {
    test('grantQuickAdFreeMinutes(30) activates temporary ad-free access', () async {
      expect(await SubscriptionService.instance.isAdFree(), isFalse);
      await SubscriptionService.instance.grantQuickAdFreeMinutes(30);
      expect(await SubscriptionService.instance.isAdFree(), isTrue);
      final remaining = await SubscriptionService.instance.getRemainingAdFreeDuration();
      expect(remaining.inMinutes, inInclusiveRange(28, 31));
    });

    test('redeemPromoCode rejects TESTER2026 when allowTesterOverride is false', () async {
      final result = await SubscriptionService.instance.redeemPromoCode(
        'TESTER2026',
        allowTesterOverride: false,
      );
      expect(result.status, PromoCodeStatus.invalid);
    });
  });

  group('Monetization & RecipeDetailScreen responsive 360x780 layout', () {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      final themeName = brightness == Brightness.light ? 'light' : 'dark';

      testWidgets('PaywallScreen renders legal disclosure and quick ad CTA cleanly ($themeName)', (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: const Scaffold(body: PaywallScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('1 Kısa Reklam İzle → +30 Dk Reklamsız'), findsOneWidget);
        expect(find.text('Gizlilik Politikası & Kullanım Koşulları'), findsOneWidget);
        expect(find.textContaining('24 saat önce iptal edilmediği'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('RecipeDetailScreen mounts RecipeDetailBannerAd cleanly ($themeName)', (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: RecipeDetailScreen(match: _sampleRecipeMatch()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Zeytinyağlı Enginar'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Hazırlanışı'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.byType(RecipeDetailBannerAd), findsOneWidget);
        expect(find.text('Hazırlanışı'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
