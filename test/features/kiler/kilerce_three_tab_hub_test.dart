import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organicscore/core/theme/app_theme.dart';
import 'package:organicscore/features/kiler/domain/kiler_models.dart';
import 'package:organicscore/features/kiler/domain/kiler_service.dart';
import 'package:organicscore/features/kiler/presentation/kiler_pantry_screen.dart';
import 'package:organicscore/features/kiler/presentation/kilerce_hub_screen.dart';
import 'package:organicscore/features/kiler/presentation/kilerce_secondary_pages.dart';
import 'package:organicscore/features/recipes/data/in_memory_meal_module_repository.dart';
import 'package:organicscore/features/recipes/domain/meal_module_notifier.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Kilerce 3-Tab Hub & Borderless Card Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    testWidgets(
      'BioMinimalUi.cardDecoration removes default border and supports accentBorder',
      (tester) async {
        late BoxDecoration defaultDecoration;
        late BoxDecoration accentedDecoration;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Builder(
              builder: (context) {
                defaultDecoration = BioMinimalUi.cardDecoration(context);
                accentedDecoration = BioMinimalUi.cardDecoration(
                  context,
                  accentBorder: AppColors.primaryEmerald,
                );
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(defaultDecoration.border, isNull);
        expect(accentedDecoration.border, isNotNull);
      },
    );

    for (final entry in <String, ThemeData>{
      'light': AppTheme.lightTheme,
      'dark': AppTheme.amoledDarkTheme,
    }.entries) {
      testWidgets(
        'KilerceHubScreen shows 3 tabs, tabless Tarifler, and Kilerim/Barkod cards in Alisveris (${entry.key})',
        (tester) async {
          tester.view.physicalSize = const Size(360, 780);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          final originalState = KilerService.instance.value;
          addTearDown(() {
            KilerService.instance.value = originalState;
          });
          final nowMs = DateTime.now().millisecondsSinceEpoch;
          KilerService.instance.value = KilerState(
            pantryItems: [
              PantryItem(
                id: 1,
                name: 'Salkım Domates',
                normalizedTag: 'domates',
                brand: 'Pazar',
                category: 'Sebze',
                storageZone: StorageZone.fridge,
                quantityLevel: QuantityLevel.full,
                unitLabel: '1 Kg',
                healthScore: 95,
                addedAt: nowMs,
                expiresAt: nowMs + (6 * 86400000),
              ),
            ],
            shoppingItems: const [],
          );

          final repo = InMemoryMealModuleRepository();

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                mealModuleRepositoryProvider.overrideWithValue(repo),
                activeProfileLoaderProvider.overrideWithValue(() async => null),
              ],
              child: MaterialApp(
                theme: entry.value,
                home: const KilerceHubScreen(autoShowUserGuide: false),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Exactly 3 bottom tabs; Kilerim is NOT a bottom tab
          expect(find.text('Yemek Listem'), findsOneWidget);
          expect(find.text('Tarifler'), findsOneWidget);
          expect(find.text('Alışveriş'), findsOneWidget);
          expect(find.text('Kilerim'), findsNothing);
          expect(find.text('Bugünün öğünleri'), findsOneWidget);

          // Switch to Tarifler tab -> tabless recipe catalog
          await tester.tap(find.text('Tarifler'));
          await tester.pumpAndSettle();
          expect(find.text('Filtrele'), findsOneWidget);
          expect(find.textContaining('Tarif Keşfet'), findsNothing);

          // Switch to Alisveris tab -> Kilerim and Barkod & Analiz cards next to Profile
          await tester.tap(find.text('Alışveriş'));
          await tester.pumpAndSettle();

          final kilerCard = find.text('Kilerim');
          await tester.scrollUntilVisible(
            kilerCard,
            200,
            scrollable: find.byType(Scrollable).last,
          );
          await tester.pumpAndSettle();

          expect(kilerCard, findsOneWidget);
          expect(find.text('Barkod & Analiz'), findsOneWidget);
          expect(find.text('Aile & Beslenme Profilleri'), findsOneWidget);
          expect(find.text('Uygulama Ayarları'), findsOneWidget);

          // Tap Kilerim card -> pushes KilerPantryPage
          await tester.tap(kilerCard);
          await tester.pumpAndSettle();

          expect(find.byType(KilerPantryPage), findsOneWidget);
          expect(find.byType(KilerPantryScreen), findsOneWidget);
          expect(find.text('Ne Pişirsem?'), findsOneWidget);

          // Pop back cleanly
          await tester.pageBack();
          await tester.pumpAndSettle();
          expect(find.byType(KilerPantryPage), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
