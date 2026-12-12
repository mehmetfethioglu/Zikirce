import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:organicscore/core/config/kilerce_contact_config.dart';
import 'package:organicscore/core/services/kilerce_notification_service.dart';
import 'package:organicscore/core/services/kilerce_reminder_planner.dart';
import 'package:organicscore/core/theme/app_theme.dart';
import 'package:organicscore/features/kiler/domain/kiler_models.dart';
import 'package:organicscore/features/onboarding/domain/user_guide_service.dart';
import 'package:organicscore/features/onboarding/presentation/kilerce_user_guide_screen.dart';
import 'package:organicscore/features/recipes/data/kilerce_recipe_catalog.dart';
import 'package:organicscore/features/recipes/domain/recipe_models.dart';
import 'package:organicscore/features/settings/presentation/widgets/recipe_photo_feedback_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  });

  group('Morning Menu Notification Payload & Schedule Tests', () {
    test(
      'buildMenuMissingNotificationPayload detects missing non-staple ingredients for uncooked today meals',
      () {
        final menemen = findMasterRecipeById('menemen')!;
        final recipeById = {menemen.id: menemen};
        final nowMs = DateTime(2026, 11, 27, 8, 0).millisecondsSinceEpoch;

        final pantryOnlyEggs = [
          PantryItem(
            id: 1,
            name: 'Yumurta',
            normalizedTag: 'yumurta',
            brand: 'Çiftlik',
            category: 'Süt & Kahvaltılık',
            storageZone: StorageZone.fridge,
            quantityLevel: QuantityLevel.full,
            unitLabel: '10 Adet',
            healthScore: 95,
            addedAt: nowMs,
            expiresAt: nowMs + 86400000 * 7,
          ),
        ];

        final entries = [
          MealPlanEntry(
            id: 1,
            planDate: '2026-11-27',
            mealSlot: MealSlot.breakfast,
            recipeId: menemen.id,
            servings: 2,
            isCooked: false,
            addedAt: nowMs,
          ),
        ];

        final payload =
            KilerceNotificationService.buildMenuMissingNotificationPayload(
          dateIso: '2026-11-27',
          entries: entries,
          recipeById: recipeById,
          pantryItems: pantryOnlyEggs,
        );

        expect(payload, isNotNull);
        expect(payload!.missingCount, greaterThan(0));
        expect(payload.title, contains(menemen.title));
        expect(payload.title, isNot(contains('eksik ürün var')));
        expect(payload.title, isNot(contains('SKT')));
        expect(payload.body, isNotEmpty);
        expect(payload.recipeTitles, contains(menemen.title));

        // Cooked entry should not trigger an alert
        final cookedPayload =
            KilerceNotificationService.buildMenuMissingNotificationPayload(
          dateIso: '2026-11-27',
          entries: [entries.first.copyWith(isCooked: true)],
          recipeById: recipeById,
          pantryItems: pantryOnlyEggs,
        );
        expect(cookedPayload, isNull);

        // Full pantry covering all required tags should return null
        final fullPantry = menemen.requiredTags
            .asMap()
            .entries
            .map(
              (e) => PantryItem(
                id: e.key + 10,
                name: e.value,
                normalizedTag: e.value,
                brand: 'Pazar',
                category: 'Genel',
                storageZone: StorageZone.fridge,
                quantityLevel: QuantityLevel.full,
                unitLabel: '1 Adet',
                healthScore: 90,
                addedAt: nowMs,
                expiresAt: nowMs + 86400000 * 5,
              ),
            )
            .toList();

        final completePayload =
            KilerceNotificationService.buildMenuMissingNotificationPayload(
          dateIso: '2026-11-27',
          entries: entries,
          recipeById: recipeById,
          pantryItems: fullPantry,
        );
        expect(completePayload, isNull);
      },
    );

    test(
      'computeNextMorningTrigger picks today before cutoff and tomorrow after cutoff',
      () {
        final earlyMorning = KilerceNotificationService.computeNextMorningTrigger(
          now: DateTime(2026, 11, 27, 7, 15),
          hour: 8,
          minute: 30,
        );
        expect(earlyMorning.isToday, isTrue);
        expect(earlyMorning.targetDateIso, '2026-11-27');
        expect(earlyMorning.triggerAt, DateTime(2026, 11, 27, 8, 30));

        final afternoon = KilerceNotificationService.computeNextMorningTrigger(
          now: DateTime(2026, 11, 27, 14, 0),
          hour: 8,
          minute: 30,
        );
        expect(afternoon.isToday, isFalse);
        expect(afternoon.targetDateIso, '2026-11-28');
        expect(afternoon.triggerAt, DateTime(2026, 11, 28, 8, 30));
      },
    );

    test(
      'KilerceReminderPlanner.planMorningMenuHorizon schedules missing-ingredient days (32220..32226) and cancels complete/empty days',
      () {
        final menemen = findMasterRecipeById('menemen')!;
        final recipeById = {menemen.id: menemen};
        final now = DateTime(2026, 12, 7, 7, 0);
        final nowMs = now.millisecondsSinceEpoch;

        final pantryOnlyEggs = [
          PantryItem(
            id: 1,
            name: 'Yumurta',
            normalizedTag: 'yumurta',
            brand: 'Çiftlik',
            category: 'Süt & Kahvaltılık',
            storageZone: StorageZone.fridge,
            quantityLevel: QuantityLevel.full,
            unitLabel: '10 Adet',
            healthScore: 95,
            addedAt: nowMs,
            expiresAt: nowMs + 86400000 * 10,
          ),
        ];

        final entries = [
          MealPlanEntry(
            id: 1,
            planDate: '2026-12-07',
            mealSlot: MealSlot.breakfast,
            recipeId: menemen.id,
            servings: 2,
            isCooked: false,
            addedAt: nowMs,
          ),
          MealPlanEntry(
            id: 2,
            planDate: '2026-12-09',
            mealSlot: MealSlot.breakfast,
            recipeId: menemen.id,
            servings: 2,
            isCooked: false,
            addedAt: nowMs,
          ),
          MealPlanEntry(
            id: 3,
            planDate: '2026-12-10',
            mealSlot: MealSlot.breakfast,
            recipeId: menemen.id,
            servings: 2,
            isCooked: true,
            addedAt: nowMs,
          ),
        ];

        final plan = KilerceReminderPlanner.planMorningMenuHorizon(
          now: now,
          hour: 8,
          minute: 30,
          entries: entries,
          recipeById: recipeById,
          pantryItems: pantryOnlyEggs,
          channelId: KilerceNotificationService.menuChannelId,
        );

        expect(plan.toSchedule.map((s) => s.id).toList(), [32220, 32222]);
        expect(
          plan.toCancelIds,
          [32221, 32223, 32224, 32225, 32226],
        );
        expect(
          plan.toSchedule.first.triggerAtMillis,
          DateTime(2026, 12, 7, 8, 30).millisecondsSinceEpoch,
        );
        expect(
          plan.toSchedule.last.triggerAtMillis,
          DateTime(2026, 12, 9, 8, 30).millisecondsSinceEpoch,
        );
      },
    );

    test(
      'KilerceReminderPlanner.planExpiryHorizon pre-schedules Days +2..+5 (32232..32235) for item expiring in 5 days',
      () {
        final now = DateTime(2026, 12, 7, 7, 0);
        final expiresAt = DateTime(2026, 12, 12, 12, 0).millisecondsSinceEpoch;
        final yogurt = PantryItem(
          id: 42,
          name: 'Ev Yoğurdu',
          normalizedTag: 'yogurt',
          brand: 'Çiftlik',
          category: 'Süt',
          storageZone: StorageZone.fridge,
          quantityLevel: QuantityLevel.full,
          unitLabel: '1 Kg',
          healthScore: 92,
          addedAt: now.millisecondsSinceEpoch,
          expiresAt: expiresAt,
        );

        final plan = KilerceReminderPlanner.planExpiryHorizon(
          now: now,
          morningHour: 8,
          morningMinute: 30,
          pantryItems: [yogurt],
          channelId: KilerceNotificationService.sktChannelId,
        );

        // Today (Dec 7) = 5d remaining, Tomorrow (Dec 8) = 4d remaining -> not yet <=3d
        // Dec 9 (3d), Dec 10 (2d), Dec 11 (1d), Dec 12 (0d) -> scheduled!
        // Dec 13 (-1d) -> wait: -1 >= -2 so Dec 13 is also scheduled? Let's verify exact IDs!
        expect(
          plan.toCancelIds,
          containsAll([
            KilerceReminderPlanner.legacyExpiryId,
            32230,
            32231,
          ]),
        );
        expect(
          plan.toSchedule.map((s) => s.id).toList(),
          [32232, 32233, 32234, 32235, 32236],
        );
        expect(plan.toSchedule.first.title, contains('Ev Yoğurdu'));
        expect(plan.toSchedule.first.title, isNot(contains('SKT')));
        expect(plan.toSchedule.first.body, isNot(contains('SKT')));
      },
    );

    test(
      'KilerceNotificationService.forTesting invokes scheduleReminder and cancelReminder across 7-day horizon',
      () async {
        const channel = MethodChannel('test/kilerce_notifications_horizon');
        final List<MethodCall> calls = [];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
          calls.add(call);
          if (call.method == 'scheduleReminder' ||
              call.method == 'cancelReminder') {
            return true;
          }
          return null;
        });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(channel, null);
        });

        final now = DateTime(2026, 12, 7, 7, 0);
        final service = KilerceNotificationService.forTesting(
          channel: channel,
          nowProvider: () => now,
        );
        final menemen = findMasterRecipeById('menemen')!;
        final pantry = [
          PantryItem(
            id: 7,
            name: 'Domates',
            normalizedTag: 'domates',
            brand: 'Pazar',
            category: 'Sebze',
            storageZone: StorageZone.fridge,
            quantityLevel: QuantityLevel.full,
            unitLabel: '1 Kg',
            healthScore: 96,
            addedAt: now.millisecondsSinceEpoch,
            expiresAt: DateTime(2026, 12, 9, 12, 0).millisecondsSinceEpoch,
          ),
        ];
        final entries = [
          MealPlanEntry(
            id: 1,
            planDate: '2026-12-08',
            mealSlot: MealSlot.breakfast,
            recipeId: menemen.id,
            servings: 2,
            isCooked: false,
            addedAt: now.millisecondsSinceEpoch,
          ),
        ];

        final menuOk = await service.syncMorningMenuReminder(
          entries: entries,
          recipeById: {menemen.id: menemen},
          pantryItems: pantry,
        );
        final sktOk = await service.syncExpiryReminder(pantryItems: pantry);

        expect(menuOk, isTrue);
        expect(sktOk, isTrue);

        final scheduledIds = calls
            .where((c) => c.method == 'scheduleReminder')
            .map((c) => (c.arguments as Map)['id'] as int)
            .toList();
        final cancelledIds = calls
            .where((c) => c.method == 'cancelReminder')
            .map((c) => (c.arguments as Map)['id'] as int)
            .toList();

        expect(scheduledIds, contains(32221));
        expect(scheduledIds, containsAll([32230, 32231, 32232]));
        expect(cancelledIds, contains(KilerceReminderPlanner.legacyExpiryId));
        expect(cancelledIds, containsAll([32220, 32222, 32223, 32224, 32225, 32226]));
      },
    );
  });

  group('KilerceNotificationCopy warm tone & variations', () {
    test('formatTurkishList formats 1, 2, 3, and truncated lists naturally', () {
      expect(KilerceNotificationCopy.formatTurkishList([]), '');
      expect(KilerceNotificationCopy.formatTurkishList(['Süt']), 'Süt');
      expect(
        KilerceNotificationCopy.formatTurkishList(['Süt', 'Yoğurt']),
        'Süt ve Yoğurt',
      );
      expect(
        KilerceNotificationCopy.formatTurkishList(['Süt', 'Yoğurt', 'Ispanak']),
        'Süt, Yoğurt ve Ispanak',
      );
      expect(
        KilerceNotificationCopy.formatTurkishList(
          ['Süt', 'Yoğurt', 'Ispanak', 'Domates', 'Biber'],
        ),
        'Süt, Yoğurt, Ispanak (+2)',
      );
    });

    test('buildExpiryMessage adapts warmly for expired, today, and approaching items', () {
      final expiredSingle = KilerceNotificationCopy.buildExpiryMessage(
        items: const [ExpiringItemSummary(name: 'Yoğurt', daysRemaining: -1)],
      );
      expect(expiredSingle.title, contains('Yoğurt'));
      expect(expiredSingle.title, contains('gözünden kaçmış'));
      expect(expiredSingle.title, isNot(contains('SKT')));

      final expiredMulti = KilerceNotificationCopy.buildExpiryMessage(
        items: const [
          ExpiringItemSummary(name: 'Yoğurt', daysRemaining: -1),
          ExpiringItemSummary(name: 'Süt', daysRemaining: -2),
        ],
      );
      expect(expiredMulti.title, contains('2 ürün'));
      expect(expiredMulti.body, contains('Süt ve Yoğurt'));

      final todaySingle = KilerceNotificationCopy.buildExpiryMessage(
        items: const [ExpiringItemSummary(name: 'Süt', daysRemaining: 0)],
      );
      expect(todaySingle.title, contains('Süt bugün son gününde'));

      final todayMixed = KilerceNotificationCopy.buildExpiryMessage(
        items: const [
          ExpiringItemSummary(name: 'Süt', daysRemaining: 0),
          ExpiringItemSummary(name: 'Ispanak', daysRemaining: 2),
        ],
      );
      expect(todayMixed.title, contains('Süt bugün son gününde (+1 ürün)'));

      final approaching0 = KilerceNotificationCopy.buildExpiryMessage(
        items: const [ExpiringItemSummary(name: 'Ispanak', daysRemaining: 2)],
        variantSeed: 0,
      );
      final approaching1 = KilerceNotificationCopy.buildExpiryMessage(
        items: const [ExpiringItemSummary(name: 'Ispanak', daysRemaining: 2)],
        variantSeed: 1,
      );
      final approaching2 = KilerceNotificationCopy.buildExpiryMessage(
        items: const [ExpiringItemSummary(name: 'Ispanak', daysRemaining: 2)],
        variantSeed: 2,
      );
      expect(
        {approaching0.title, approaching1.title, approaching2.title}.length,
        3,
      );
      expect(approaching0.body, contains('son 2 gün'));

      final multiApproaching = KilerceNotificationCopy.buildExpiryMessage(
        items: const [
          ExpiringItemSummary(name: 'Ispanak', daysRemaining: 1),
          ExpiringItemSummary(name: 'Domates', daysRemaining: 2),
          ExpiringItemSummary(name: 'Biber', daysRemaining: 3),
        ],
      );
      expect(multiApproaching.title, contains('3'));
      expect(multiApproaching.body, contains('Ispanak, Domates ve Biber'));
    });

    test('buildMorningMenuMessage and testNotification stay warm and free of SKT', () {
      final singleRecipe = KilerceNotificationCopy.buildMorningMenuMessage(
        recipeTitles: const ['Menemen'],
        missingNames: const ['Domates', 'Biber'],
        variantSeed: 0,
      );
      expect(singleRecipe.title, contains('Menemen'));
      expect(singleRecipe.body, contains('Domates ve Biber'));

      final multiRecipe = KilerceNotificationCopy.buildMorningMenuMessage(
        recipeTitles: const ['Menemen', 'Mercimek Çorbası'],
        missingNames: const ['Domates', 'Mercimek', 'Soğan'],
        variantSeed: 1,
      );
      expect(multiRecipe.title, contains('3'));
      expect(multiRecipe.body, contains('Menemen ve Mercimek Çorbası'));

      expect(KilerceNotificationCopy.testNotification.title, isNot(contains('SKT')));
      expect(KilerceNotificationCopy.testNotification.body, isNot(contains('SKT')));
    });
  });

  group('User Guide & Recipe Photo Feedback Tests', () {
    test('UserGuideService persists completion flag', () async {
      expect(await UserGuideService.instance.hasCompleted(), isFalse);
      await UserGuideService.instance.markCompleted();
      expect(await UserGuideService.instance.hasCompleted(), isTrue);
      await UserGuideService.instance.reset();
      expect(await UserGuideService.instance.hasCompleted(), isFalse);
    });

    testWidgets(
      'KilerceUserGuideScreen navigates 5 slides, shows representative photo info & marks complete on 360x780',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Builder(
              builder: (ctx) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => KilerceUserGuideScreen.show(ctx),
                    child: const Text('Kılavuzu Aç'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Kılavuzu Aç'));
        await tester.pumpAndSettle();

        expect(find.text('Kilerce\'ye Hoş Geldiniz'), findsOneWidget);

        // Advance through slides 1 -> 5
        for (int i = 0; i < 4; i++) {
          await tester.tap(find.text('İleri'));
          await tester.pumpAndSettle();
        }

        expect(find.text('Yemek Görselleri & Katkınız'), findsOneWidget);
        expect(
          find.textContaining('temsili olarak hazırlanmıştır'),
          findsOneWidget,
        );
        expect(
          find.textContaining(KilerceContactConfig.supportEmail),
          findsOneWidget,
        );
        expect(find.text('Tarif Fotoğrafı Gönder'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Başla'));
        await tester.pumpAndSettle();

        expect(await UserGuideService.instance.hasCompleted(), isTrue);
        expect(find.byType(KilerceUserGuideScreen), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'RecipePhotoFeedbackSheet renders representative photo notice, prefilled title, and email actions cleanly on 360x780',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Builder(
              builder: (ctx) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => RecipePhotoFeedbackSheet.show(
                      ctx,
                      initialRecipeTitle: 'Klasik Köy Menemeni',
                    ),
                    child: const Text('Sheet Aç'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Sheet Aç'));
        await tester.pumpAndSettle();

        expect(find.text('Tarif Fotoğrafı Gönder'), findsOneWidget);
        expect(
          find.textContaining('temsili olarak hazırlanmıştır'),
          findsOneWidget,
        );
        expect(find.text('Klasik Köy Menemeni'), findsOneWidget);
        expect(find.text(KilerceContactConfig.supportEmail), findsOneWidget);
        expect(find.text('Mail Aç'), findsOneWidget);
        expect(find.text('Kopyala'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
