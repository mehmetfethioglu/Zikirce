import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zikirce/features/kuran/presentation/widgets/audio_sync_player_bar.dart';
import 'package:zikirce/features/kuran/presentation/widgets/mushaf_audio_page_sync_helper.dart';
import 'package:zikirce/features/kuran/providers/kuran_providers.dart';

class _TestAudioNotifier extends KuranAudioNotifier {
  _TestAudioNotifier(KuranAudioState initial) {
    state = initial;
  }

  @override
  Future<void> stop() async {
    state = state.copyWith(
      isPlaying: false,
      isLoading: false,
      clearCurrentPageId: true,
      currentWordOrder: 0,
      playbackProgress: 0.0,
      isBarVisible: false,
      isAutoFollowEnabled: true,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('KuranAudioState & Notifier tracking', () {
    test('copyWith supports currentPageId, clearCurrentPageId, and isAutoFollowEnabled', () {
      final base = KuranAudioState(
        currentSurahId: 2,
        currentAyahId: 255,
        currentPageId: 42,
        isBarVisible: true,
      );
      expect(base.isAutoFollowEnabled, isTrue);
      expect(base.currentPageId, equals(42));

      final detached = base.copyWith(isAutoFollowEnabled: false);
      expect(detached.isAutoFollowEnabled, isFalse);
      expect(detached.currentPageId, equals(42));

      final cleared = detached.copyWith(clearCurrentPageId: true);
      expect(cleared.currentPageId, isNull);
    });

    test('setAutoFollowEnabled toggles follow flag without hiding bar', () {
      final notifier = KuranAudioNotifier();
      addTearDown(notifier.dispose);

      notifier.setAutoFollowEnabled(false);
      expect(notifier.state.isAutoFollowEnabled, isFalse);

      notifier.setAutoFollowEnabled(true);
      expect(notifier.state.isAutoFollowEnabled, isTrue);
    });
  });

  group('MushafAudioPageSyncController', () {
    testWidgets('animates single-page PageController when audio advances to next page', (tester) async {
      final pageController = PageController(initialPage: 49);
      final spreadController = PageController(initialPage: 24);
      addTearDown(pageController.dispose);
      addTearDown(spreadController.dispose);

      final sync = MushafAudioPageSyncController();
      int? updatedPage;
      final sawProgrammaticDuringBuild = <bool>[];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PageView.builder(
              controller: pageController,
              itemCount: 605,
              onPageChanged: (_) => sawProgrammaticDuringBuild.add(sync.isProgrammaticSync),
              itemBuilder: (_, i) => Text('Sayfa ${i + 1}'),
            ),
          ),
        ),
      );

      final future = sync.syncToAudioPage(
        targetPage: 51,
        currentPage: 50,
        isTwoPageSpread: false,
        pageController: pageController,
        spreadPageController: spreadController,
        onActivePageUpdated: (p) => updatedPage = p,
      );

      await tester.pumpAndSettle();
      await future;

      expect(updatedPage, equals(51));
      expect(pageController.page?.round(), equals(50));
      expect(sync.isProgrammaticSync, isFalse);
      expect(sawProgrammaticDuringBuild, contains(true));
    });

    testWidgets('updates active page inside spread without unnecessary jump and advances when crossing spread', (tester) async {
      final pageController = PageController(initialPage: 0);
      final spreadController = PageController(initialPage: 0);
      addTearDown(pageController.dispose);
      addTearDown(spreadController.dispose);

      final sync = MushafAudioPageSyncController();
      int? updatedPage;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PageView.builder(
              controller: spreadController,
              itemCount: 303,
              itemBuilder: (_, i) => Text('Spread $i'),
            ),
          ),
        ),
      );

      // 1 -> 2 aynı spread (0) içinde kalır
      await sync.syncToAudioPage(
        targetPage: 2,
        currentPage: 1,
        isTwoPageSpread: true,
        pageController: pageController,
        spreadPageController: spreadController,
        onActivePageUpdated: (p) => updatedPage = p,
      );
      expect(updatedPage, equals(2));
      expect(spreadController.page?.round(), equals(0));

      // 2 -> 3 bir sonraki spread'e (1) geçer
      final future = sync.syncToAudioPage(
        targetPage: 3,
        currentPage: 2,
        isTwoPageSpread: true,
        pageController: pageController,
        spreadPageController: spreadController,
        onActivePageUpdated: (p) => updatedPage = p,
      );
      await tester.pumpAndSettle();
      await future;

      expect(updatedPage, equals(3));
      expect(spreadController.page?.round(), equals(1));
    });
  });

  group('AudioSyncPlayerBar UI', () {
    testWidgets('shows return-to-playing-page chip when detached and fits 320px width', (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final testNotifier = _TestAudioNotifier(
        KuranAudioState(
          isPlaying: true,
          currentSurahId: 2,
          currentAyahId: 255,
          currentPageId: 42,
          playbackProgress: 0.4,
          isBarVisible: true,
          isAutoFollowEnabled: false,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            kuranAudioNotifierProvider.overrideWith((_) => testNotifier),
            currentMushafPageProvider.overrideWith((_) => 10),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: AudioSyncPlayerBar(),
              ),
            ),
          ),
        ),
      );

      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Bakara • 255. Âyet'), findsOneWidget);
      expect(find.byKey(const Key('audio_sync_return_to_playing_page')), findsOneWidget);

      await tester.tap(find.byKey(const Key('audio_sync_return_to_playing_page')));
      await tester.pump();

      expect(testNotifier.state.isAutoFollowEnabled, isTrue);
    });
  });
}
