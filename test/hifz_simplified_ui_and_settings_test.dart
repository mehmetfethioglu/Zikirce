import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zikirce/core/database/app_database.dart';
import 'package:zikirce/core/theme/app_theme_colors.dart';
import 'package:zikirce/features/ezber/domain/hifz_fsrs_models.dart';
import 'package:zikirce/features/ezber/domain/hifz_fsrs_scheduler.dart';
import 'package:zikirce/features/ezber/presentation/screens/memorization_screen.dart';
import 'package:zikirce/features/ezber/providers/ezber_providers.dart';
import 'package:zikirce/features/ezber/providers/hifz_ui_prefs_provider.dart';
import 'package:zikirce/features/settings/presentation/screens/settings_hifz_page.dart';
import 'package:zikirce/features/settings/presentation/widgets/settings_ios_list_kit.dart';

HifzDailyQueue _buildSampleQueue() {
  final now = DateTime(2026, 12, 7, 10);
  final plans = <MemorizationPlan>[
    // 2 Pişmiş pages
    for (final p in [580, 581])
      MemorizationPlan(
        pageId: p,
        surahId: 78,
        scheduledReviewDate: now.subtract(const Duration(hours: 2)),
        lastReviewedDate: now.subtract(const Duration(days: 1)),
        intervalDays: 1,
        easeFactor: 2.5,
        timesReviewed: 2,
        state: HifzStage.pismis.dbValue,
      ),
    // 5 Has pages
    for (final p in [575, 576, 577, 578, 579])
      MemorizationPlan(
        pageId: p,
        surahId: 77,
        scheduledReviewDate: now.add(const Duration(days: 5)),
        lastReviewedDate: now.subtract(const Duration(days: 2)),
        intervalDays: 7,
        easeFactor: 2.5,
        timesReviewed: 5,
        state: HifzStage.has.dbValue,
      ),
  ];

  final fsrsStates = <int, HifzFsrsState>{
    for (final plan in plans) plan.pageId: HifzFsrsState.fromLegacyPlan(plan),
  };

  return HifzFsrsScheduler.buildDailyQueue(
    plans: plans,
    fsrsStates: fsrsStates,
    todayLog: null,
    config: const HifzCurriculumConfig(currentAnchorPage: 582),
    streakDays: 3,
    now: now,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Hafızlık Sadeleştirilmiş Arayüz & Ayarlar Testleri', () {
    test('HifzUiPrefsNotifier varsayılanları false ve kalıcı olarak saklanır',
        () async {
      final notifier = HifzUiPrefsNotifier();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(notifier.state, const HifzUiPrefs());

      await notifier.setShowFsrsList(true);
      await notifier.setShowRefikOnHome(true);
      await notifier.setShowFreePagePicker(true);

      expect(notifier.state.showFsrsList, isTrue);
      expect(notifier.state.showRefikOnHome, isTrue);
      expect(notifier.state.showFreePagePicker, isTrue);

      // Fresh notifier reloads persisted values
      final reloaded = HifzUiPrefsNotifier();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(reloaded.state.showFsrsList, isTrue);
      expect(reloaded.state.showRefikOnHome, isTrue);
      expect(reloaded.state.showFreePagePicker, isTrue);
    });

    testWidgets(
      'MemorizationScreen varsayılan olarak sekmesiz, 2 AppBar ikonlu ve 3 sade blokla açılır',
      (tester) async {
        final sampleQueue = _buildSampleQueue();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              hifzDailyQueueProvider.overrideWithValue(
                AsyncValue.data(sampleQueue),
              ),
            ],
            child: MaterialApp(
              theme: ThemeData(
                brightness: Brightness.light,
                extensions: const [AppThemeColors.greenLight],
              ),
              home: const MemorizationScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(TabBar), findsNothing);
        expect(find.byTooltip('604 Sayfa Ders Cetveli'), findsOneWidget);
        expect(find.byTooltip('Hafızlık Ayarları'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.byType(IconButton),
          ),
          findsNWidgets(2),
        );

        expect(find.text('Bugünün Vazifesi'), findsOneWidget);
        expect(find.text('Ezbere Başla'), findsOneWidget);
        expect(find.text('Sesli Dinlet'), findsOneWidget);
        expect(find.text('Kelime Takipli Dinleme'), findsOneWidget);
        expect(find.text('Pekiştirme Talimi'), findsOneWidget);
        expect(find.text('Hata Defteri'), findsOneWidget);

        // Opsiyonel bloklar varsayılan olarak gizli
        expect(find.text('🤝 Refik Halkası'), findsNothing);
        expect(find.text('Serbest Sayfa Başlatma'), findsNothing);
        expect(find.text('FSRS Tekrar Listesi'), findsNothing);
      },
    );

    testWidgets(
      'Pekiştirme Talimi kartına basıldığında 4 modu tek alt-çekmecede gösterir',
      (tester) async {
        final sampleQueue = _buildSampleQueue();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              hifzDailyQueueProvider.overrideWithValue(
                AsyncValue.data(sampleQueue),
              ),
            ],
            child: MaterialApp(
              theme: ThemeData(
                brightness: Brightness.light,
                extensions: const [AppThemeColors.greenLight],
              ),
              home: const MemorizationScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Pekiştirme Talimi'));
        await tester.pumpAndSettle();

        expect(find.text('Kelime Bulmaca'), findsOneWidget);
        expect(find.text('Boşluk Doldurma'), findsOneWidget);
        expect(find.text('Sonraki Ayeti Bulma'), findsOneWidget);
        expect(find.text('Seslendirme & Tilavet'), findsOneWidget);
      },
    );

    testWidgets(
      'SettingsHifzPage anahtarları açıldığında Refik, Serbest Seçici ve FSRS listesi ana ekranda görünür',
      (tester) async {
        final sampleQueue = _buildSampleQueue();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              hifzDailyQueueProvider.overrideWithValue(
                AsyncValue.data(sampleQueue),
              ),
            ],
            child: MaterialApp(
              theme: ThemeData(
                brightness: Brightness.light,
                extensions: const [AppThemeColors.greenLight],
              ),
              home: const MemorizationScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Hafızlık Ayarları'));
        await tester.pumpAndSettle();

        expect(find.byType(SettingsHifzPage), findsOneWidget);

        // Scroll down to the Ana Ekran Görünümü section and enable all 3 switches
        for (final label in [
          'Gelişmiş FSRS Tekrar Listesini Göster',
          'Refik Halkasını Ana Ekranda Göster',
          'Serbest Sayfa Seçiciyi Ana Ekranda Göster',
        ]) {
          final tileFinder = find.ancestor(
            of: find.text(label),
            matching: find.byType(SettingsSwitchTile),
          );
          final switchFinder = find.descendant(
            of: tileFinder,
            matching: find.byType(Switch),
          );
          await tester.scrollUntilVisible(
            switchFinder,
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.tap(switchFinder);
          await tester.pumpAndSettle();
        }

        // Navigate back to MemorizationScreen
        await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
        await tester.pumpAndSettle();

        for (final label in [
          '🤝 Refik Halkası',
          'Serbest Sayfa Başlatma',
          'FSRS Tekrar Listesi',
        ]) {
          await tester.scrollUntilVisible(
            find.text(label),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text(label), findsOneWidget);
        }
      },
    );
  });
}
