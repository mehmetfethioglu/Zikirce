import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lugat/core/providers/core_providers.dart';
import 'package:lugat/core/services/sound_service.dart';
import 'package:lugat/core/theme/app_theme.dart';
import 'package:lugat/data/models/puzzle_level.dart';
import 'package:lugat/data/repositories/level_repository.dart';
import 'package:lugat/features/runner/domain/runner_economy_controller.dart';
import 'package:lugat/features/stats/presentation/screens/stats_screen.dart';
import 'package:lugat/features/stats/presentation/widgets/circular_badges_carousel.dart';
import 'package:lugat/features/stats/presentation/widgets/profile_runner_career_card.dart';
import 'package:lugat/features/stats/presentation/widgets/stats_pack_section.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ProfileFakeLevelRepo implements LevelRepository {
  static const _packs = [
    QuotePack(
      id: 'rn_sozler',
      title: 'Sözler',
      subtitle: 'İman hakikatleri',
      authorGroup: 'Bediüzzaman Said Nursî',
      price: 0,
      iconName: 'auto_stories',
      accentHex: '#2A6B5C',
    ),
    QuotePack(
      id: 'rn_sualar',
      title: 'Şuâlar',
      subtitle: 'Tevhid delilleri',
      authorGroup: 'Bediüzzaman Said Nursî',
      price: 100,
      iconName: 'flare',
      accentHex: '#8C3B2B',
    ),
  ];

  static final _levels = [
    PuzzleLevel(
      id: 1,
      packId: 'rn_sozler',
      tier: 1,
      author: 'Bediüzzaman Said Nursî',
      source: 'Birinci Söz',
      template: '{0} güzeldir.',
      letters: const ['B'],
      rows: 1,
      cols: 1,
      words: const [
        PlacedWord(
          index: 0,
          word: 'BİSMİLLAH',
          display: 'Bismillah',
          clue: 'Başlangıç',
          row: 0,
          col: 0,
        ),
      ],
    ),
  ];

  @override
  List<QuotePack> get packs => _packs;

  @override
  List<PuzzleLevel> get levels => _levels;

  @override
  List<PuzzleLevel> levelsInPack(String packId) =>
      _levels.where((l) => l.packId == packId).toList(growable: false);

  @override
  QuotePack? packById(String id) =>
      _packs.where((p) => p.id == id).firstOrNull;

  @override
  PuzzleLevel getLevel(int id) => _levels.first;

  @override
  int get corpusVersion => 4;

  @override
  Future<void> ensureLoaded() async {}

  @override
  Future<void> reloadFromCache() async {}

  @override
  PuzzleLevel getDailyLevel(DateTime date) => _levels.first;
}

void main() {
  testWidgets(
    'Twilight 3-tab StatsScreen renders Genel, Basarimlar & Kulliyat cleanly on 360x640 with runner stats',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          levelRepositoryProvider.overrideWithValue(_ProfileFakeLevelRepo()),
          soundServiceProvider.overrideWithValue(const NoopSoundService()),
        ],
      );
      addTearDown(container.dispose);

      await container
          .read(runnerEconomyControllerProvider.notifier)
          .recordRunResult(
            distanceMeters: 420,
            coinsCollected: 35,
            remainingRunSeconds: 22,
          );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const StatsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ProfileRunnerCareerCard), findsOneWidget);
      expect(find.text('Koşu & Menzil Karnesi'), findsOneWidget);
      expect(find.text('Menzil 2/23'), findsOneWidget);
      expect(find.text('420m'), findsAtLeastNWidgets(1));
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const Key('profile_tab_badges')));
      await tester.pumpAndSettle();
      expect(find.byType(CircularBadgesCarousel), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const Key('profile_tab_corpus')));
      await tester.pumpAndSettle();
      expect(find.byType(StatsPackSection), findsOneWidget);
      expect(find.text('Eser İlerlemesi'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
