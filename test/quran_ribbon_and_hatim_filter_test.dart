import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zikirce/core/constants/surah_data_provider.dart';
import 'package:zikirce/core/database/app_database.dart';
import 'package:zikirce/core/localization/app_localizations.dart';
import 'package:zikirce/features/gamification/providers/gamification_providers.dart';
import 'package:zikirce/features/kuran/presentation/widgets/kuran_empty_hatim_card.dart';
import 'package:zikirce/features/kuran/presentation/widgets/kuran_hatim_cards.dart';
import 'package:zikirce/features/kuran/presentation/widgets/kuran_mukabele_cards.dart';
import 'package:zikirce/features/kuran/presentation/widgets/kuran_quick_access_entries.dart';
import 'package:zikirce/features/kuran/presentation/widgets/kuran_quick_access_row.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Hatim Filtering & Badge Ribbon Tests', () {
    test('Correctly filters active vs completed hatims', () {
      final now = DateTime.now();

      final activeHatim = Hatim(
        id: 'hatim_1',
        title: 'Bireysel Hatim',
        totalPages: 604,
        completedPages: 120,
        isCompleted: false,
        isGroup: false,
        createdAt: now,
      );

      final completedHatimByFlag = Hatim(
        id: 'hatim_2',
        title: '1. Hatm-i Şerif',
        totalPages: 604,
        completedPages: 604,
        isCompleted: true,
        isGroup: false,
        createdAt: now,
      );

      final completedHatimByPages = Hatim(
        id: 'hatim_3',
        title: 'Ramazan Hatmi',
        totalPages: 604,
        completedPages: 604,
        isCompleted: false,
        isGroup: false,
        createdAt: now,
      );

      final activeMukabele = Hatim(
        id: 'mukabele_1',
        title: 'Mukabele Hatmi',
        totalPages: 604,
        completedPages: 45,
        isCompleted: false,
        isGroup: false,
        createdAt: now,
      );

      final allHatims = [
        activeHatim,
        completedHatimByFlag,
        completedHatimByPages,
        activeMukabele,
      ];

      final activeList = allHatims.where((h) => !h.isCompleted && h.completedPages < 604).toList();
      final completedList = allHatims.where((h) => h.isCompleted || h.completedPages >= 604).toList();

      expect(activeList.length, equals(2));
      expect(activeList.map((h) => h.id), containsAll(['hatim_1', 'mukabele_1']));

      expect(completedList.length, equals(2));
      expect(completedList.map((h) => h.id), containsAll(['hatim_2', 'hatim_3']));
    });

    test('isMukabeleHatim identifies mukabele IDs and titles without matching personal hatims', () {
      final now = DateTime.now();
      expect(
        isMukabeleHatim(Hatim(
          id: 'mukabele_123',
          title: 'Ramazan Hatmi',
          totalPages: 604,
          completedPages: 10,
          isCompleted: false,
          isGroup: false,
          createdAt: now,
        )),
        isTrue,
      );
      expect(
        isMukabeleHatim(Hatim(
          id: 'hatim_456',
          title: 'Özel Mukabele Takibi',
          totalPages: 604,
          completedPages: 10,
          isCompleted: false,
          isGroup: false,
          createdAt: now,
        )),
        isTrue,
      );
      expect(
        isMukabeleHatim(Hatim(
          id: 'hatim_789',
          title: 'Bireysel Hatim',
          totalPages: 604,
          completedPages: 10,
          isCompleted: false,
          isGroup: false,
          createdAt: now,
        )),
        isFalse,
      );
    });
  });

  group('KuranQuickAccessSection Active Mukabele Deduplication', () {
    Widget buildHarness({
      required Hatim? activeMukabele,
      required List<Hatim> allHatims,
    }) {
      return ProviderScope(
        overrides: [
          customBadgesProvider.overrideWith((ref) async => const []),
        ],
        child: MaterialApp(
          locale: const Locale('tr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Builder(
            builder: (ctx) => MediaQuery(
              data: MediaQuery.of(ctx).copyWith(
                textScaler: const TextScaler.linear(0.5),
              ),
              child: Scaffold(
                body: KuranQuickAccessSection(
                  activeMukabeleAsync: AsyncValue.data(activeMukabele),
                  hatimsAsync: AsyncValue.data(allHatims),
                  hatimStats: null,
                  streaks: const SurahStreaksData(),
                  dynamicSurah: SurahDataProvider.getDynamicSurah(),
                  primaryTextColor: Colors.black,
                  accentGreen: const Color(0xFF2D7D76),
                  onOpenMushaf: (_, {activeHatim, targetSurah, streakKey}) {},
                  onOpenMukabele: ({activeHatim, initialPage = 1, initialJuz}) {},
                  onShowQuickSurahSheet: () {},
                  onShowCreateHatimDialog: () {},
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets(
        'renders exactly 1 ActiveMukabeleCard and 1 ActiveHatimCard when both exist',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final now = DateTime.now();
      final mukabele = Hatim(
        id: 'mukabele_1',
        title: 'Ramazan Mukabelesi',
        totalPages: 604,
        completedPages: 25,
        isCompleted: false,
        isGroup: false,
        createdAt: now,
      );
      final personal = Hatim(
        id: 'hatim_1',
        title: 'Bireysel Hatim',
        totalPages: 604,
        completedPages: 40,
        isCompleted: false,
        isGroup: false,
        createdAt: now,
      );

      await tester.pumpWidget(
        buildHarness(activeMukabele: mukabele, allHatims: [mukabele, personal]),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ActiveMukabeleCard), findsOneWidget);
      expect(find.byType(ActiveHatimCard), findsOneWidget);
      expect(find.text('Ramazan Mukabelesi'), findsOneWidget);
      expect(find.text('Bireysel Hatim'), findsOneWidget);
    });

    testWidgets(
        'renders 1 ActiveMukabeleCard and EmptyHatimCard when only mukabele hatims exist',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final now = DateTime.now();
      final mukabele1 = Hatim(
        id: 'mukabele_1',
        title: 'Ramazan Mukabelesi',
        totalPages: 604,
        completedPages: 25,
        isCompleted: false,
        isGroup: false,
        createdAt: now,
      );
      final mukabele2 = Hatim(
        id: 'mukabele_2',
        title: 'İkinci Mukabele',
        totalPages: 604,
        completedPages: 10,
        isCompleted: false,
        isGroup: false,
        createdAt: now.subtract(const Duration(days: 1)),
      );

      await tester.pumpWidget(
        buildHarness(
          activeMukabele: mukabele1,
          allHatims: [mukabele1, mukabele2],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ActiveMukabeleCard), findsOneWidget);
      expect(find.byType(ActiveHatimCard), findsNothing);
      expect(find.byType(EmptyHatimCard), findsOneWidget);
    });
  });
}
