import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lugat/app.dart';
import 'package:lugat/core/providers/core_providers.dart';
import 'package:lugat/features/lobby/presentation/screens/home_lobby_screen.dart';
import 'package:lugat/features/lobby/presentation/screens/medrese_sessions_screen.dart';
import 'package:lugat/features/lobby/world_25d/town_loot_controller.dart';
import 'package:lugat/features/progress/state/progress_controller.dart';
import 'package:lugat/features/release_notes/domain/release_notes_catalog.dart';
import 'package:lugat/features/session/presentation/screens/session_screen.dart';
import 'package:lugat/features/stats/presentation/screens/stats_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _holdVideo(WidgetTester tester, Duration duration) async {
  final end = DateTime.now().add(duration);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 50));
    await Future<void>.delayed(const Duration(milliseconds: 30));
  }
}

Future<void> _waitForFinder(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 25),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 50));
    if (finder.evaluate().isNotEmpty) return;
    await Future<void>.delayed(const Duration(milliseconds: 40));
  }
  expect(finder, findsWidgets);
}

Future<void> _waitUntilGone(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 20),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 50));
    if (finder.evaluate().isEmpty) return;
    await Future<void>.delayed(const Duration(milliseconds: 40));
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Cuhela Yol A & Bereket Hasadı emulator demo recording flow', (
    tester,
  ) async {
    debugPrint('DEMO: Initializing SharedPreferences & progress...');
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    final progressCtrl = container.read(progressControllerProvider.notifier);
    await progressCtrl.init();

    final baseProgress = container.read(progressControllerProvider).progress;
    await progressCtrl.applyExternalProgress(
      baseProgress.copyWith(
        hasSeenOnboarding: true,
        lastSeenReleaseVersion: kCurrentAppVersion,
        coins: 120,
        streakDays: 3,
        soundEnabled: false,
        musicEnabled: false,
        voiceNarrationEnabled: false,
      ),
    );

    await container.read(townLootControllerProvider.notifier).spawnSessionHarvest(
          packId: 'rn_mesnevi',
          earnedCoins: 48,
          earnedIrfanPoints: 60,
          packs: container.read(levelRepositoryProvider).packs,
        );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const LugatApp(),
      ),
    );

    debugPrint('DEMO: Scene 1 - 2.5D Yol A Twilight Lobby & Bereket Hasadı');
    await _waitForFinder(tester, find.byType(HomeLobbyScreen));
    await _waitForFinder(tester, find.byKey(const Key('lobby_harvest_pill')));
    await _holdVideo(tester, const Duration(milliseconds: 3500));

    debugPrint('DEMO: Scene 2 - Bereket Hasadı Magnetic Sweep');
    await tester.tap(find.byKey(const Key('lobby_harvest_pill')));
    await _waitUntilGone(tester, find.byKey(const Key('lobby_harvest_pill')));
    await _holdVideo(tester, const Duration(milliseconds: 2200));

    debugPrint('DEMO: Scene 3 - Locked Medrese & Yol A Unlock Sheet');
    await tester.tap(find.byKey(const Key('landmark_kumbet_l1_d4')));
    await _waitForFinder(tester, find.byKey(const Key('island_action_button')));
    await _holdVideo(tester, const Duration(milliseconds: 1200));
    await tester.tap(find.byKey(const Key('island_action_button')));
    await _waitForFinder(tester, find.textContaining('Akçe ile Medreseyi Aç'));
    await _holdVideo(tester, const Duration(milliseconds: 2200));
    await tester.tap(find.byIcon(Icons.close_rounded).last);
    await _holdVideo(tester, const Duration(milliseconds: 900));

    debugPrint('DEMO: Scene 4 - Walk into El-Ezher Medresesi');
    await tester.tap(find.byKey(const Key('landmark_kumbet_l1_d2')));
    await _waitForFinder(tester, find.byKey(const Key('island_action_button')));
    await _holdVideo(tester, const Duration(milliseconds: 1000));
    await tester.tap(find.byKey(const Key('island_action_button')));
    await _waitForFinder(tester, find.byType(MedreseSessionsScreen));
    await _holdVideo(tester, const Duration(milliseconds: 4000));

    debugPrint('DEMO: Scene 5 - Kelime Avı Session Arena');
    final startBtn = find.textContaining('Başlat').first;
    await _waitForFinder(tester, startBtn);
    await tester.tap(startBtn);
    await _waitForFinder(tester, find.byType(SessionScreen));
    await _holdVideo(tester, const Duration(milliseconds: 3500));

    await tester.tap(find.byTooltip('Oturumdan çık'));
    await _waitForFinder(tester, find.text('Çık'));
    await _holdVideo(tester, const Duration(milliseconds: 800));
    await tester.tap(find.text('Çık'));
    await _waitForFinder(tester, find.byType(MedreseSessionsScreen));
    await _holdVideo(tester, const Duration(milliseconds: 1200));

    await tester.tap(find.byTooltip('Medreseden çık'));
    await _waitForFinder(tester, find.byType(HomeLobbyScreen));
    await _holdVideo(tester, const Duration(milliseconds: 1500));

    debugPrint('DEMO: Scene 6 - Profile & Evolving Companion');
    await tester.tap(find.byKey(const Key('lobby_profile_avatar')));
    await _waitForFinder(tester, find.byType(StatsScreen));
    await _holdVideo(tester, const Duration(milliseconds: 2500));

    await tester.tap(find.byTooltip('Geri dön'));
    await _waitForFinder(tester, find.byType(HomeLobbyScreen));
    await _holdVideo(tester, const Duration(milliseconds: 1500));

    expect(tester.takeException(), isNull);
    debugPrint('DEMO: Completed cleanly');
  });
}
