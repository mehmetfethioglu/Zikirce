import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zikirce/core/session/session_providers.dart';
import 'package:zikirce/core/session/user_session.dart';
import 'package:zikirce/features/kuran/data/tilavet_secdesi_data.dart';
import 'package:zikirce/features/kuran/data/tilavet_secdesi_pending_repository.dart';
import 'package:zikirce/features/kuran/presentation/widgets/tilavet_secdesi_exit_dialog.dart';
import 'package:zikirce/features/kuran/presentation/widgets/tilavet_secdesi_prompt_coordinator.dart';
import 'package:zikirce/features/kuran/providers/tilavet_secdesi_provider.dart';
import 'package:zikirce/features/kuran/providers/tilavet_secdesi_session_tracker.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('TilavetSecdesiSessionTracker & PendingRepository', () {
    test('secde page visibility does not increment debt automatically and filters quick swipes', () async {
      final container = ProviderContainer(
        overrides: [
          initialSessionStateProvider.overrideWithValue(
            SessionState(
              sessions: [UserSession.defaultSession()],
              activeSessionId: UserSession.defaultSessionId,
              isLoading: false,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      const repo = TilavetSecdesiPendingRepository();
      final tracker = TilavetSecdesiSessionTracker(
        repository: repo,
        sessionId: UserSession.defaultSessionId,
        source: 'mushaf',
        dwellDuration: const Duration(milliseconds: 60),
      );
      addTearDown(tracker.dispose);

      // Hızlı geçiş (< dwellDuration)
      tracker.onVisiblePagesChanged(const [176]);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      tracker.onVisiblePagesChanged(const [177]);
      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(tracker.hasEncountered, isFalse);
      expect(await repo.loadPending(UserSession.defaultSessionId), isNull);
      expect(container.read(tilavetSecdesiDebtProvider), equals(0));

      // Kalıcı bekleme (>= dwellDuration)
      tracker.onVisiblePagesChanged(const [251]);
      await Future<void>.delayed(const Duration(milliseconds: 90));

      expect(tracker.encounteredPages, equals({251}));
      expect(container.read(tilavetSecdesiDebtProvider), equals(0));
      final saved = await repo.loadPending(UserSession.defaultSessionId);
      expect(saved, isNotNull);
      expect(saved!.pages, equals([251]));
    });

    test('audio verse reached immediately records secde and persists recovery state', () async {
      const repo = TilavetSecdesiPendingRepository();
      final session1 = TilavetSecdesiSessionTracker(
        repository: repo,
        sessionId: UserSession.defaultSessionId,
        source: 'mushaf',
        dwellDuration: const Duration(seconds: 5),
      );

      // Alak 19 (598. sayfa)
      session1.onAudioVerseReached(surahId: 96, ayahId: 19);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(session1.encounteredPages, equals({598}));
      session1.dispose();

      // Yeni oturum (uygulama arkaplandan/kapanmadan açılınca)
      final session2 = TilavetSecdesiSessionTracker(
        repository: repo,
        sessionId: UserSession.defaultSessionId,
        source: 'mushaf',
        dwellDuration: Duration.zero,
      );
      addTearDown(session2.dispose);

      final pending = await session2.loadPreviousSessionPending();
      expect(pending.map((e) => e.page).toList(), equals([598]));

      // Aynı sayfada açıldıysa markPreviousSessionResolved tekrar tetiklemeyi önler
      await session2.markPreviousSessionResolved(
        pending.map((e) => e.page),
        currentVisiblePages: const [598],
      );
      session2.onVisiblePagesChanged(const [598]);
      expect(session2.hasEncountered, isFalse);
      expect(await repo.loadPending(UserSession.defaultSessionId), isNull);

      // Kullanıcı sayfadan ayrılıp geri dönerse yeniden takip edilir
      session2.onVisiblePagesChanged(const [599]);
      session2.onVisiblePagesChanged(const [598]);
      expect(session2.encounteredPages, equals({598}));
    });
  });

  group('TilavetSecdesiExitDialog & PromptCoordinator', () {
    testWidgets('shows session completion prompt and applies selected debt count on 320px width', (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final secdes = [
        TilavetSecdesiData.getSecdeForPage(176)!,
        TilavetSecdesiData.getSecdeForPage(251)!,
      ];

      late WidgetRef capturedRef;
      TilavetSecdesiPromptResult? promptResult;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialSessionStateProvider.overrideWithValue(
              SessionState(
                sessions: [UserSession.defaultSession()],
                activeSessionId: UserSession.defaultSessionId,
                isLoading: false,
              ),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) {
                  capturedRef = ref;
                  return ElevatedButton(
                    onPressed: () async {
                      promptResult = await promptAndApplyTilavetSecdesi(
                        context: context,
                        ref: ref,
                        secdes: secdes,
                        isMounted: () => true,
                      );
                    },
                    child: const Text('Open'),
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Secde Âyetini Okudunuz mu?'), findsOneWidget);
      expect(find.text('Okudum, Borca Ekle (+2)'), findsOneWidget);

      // İlk âyeti kaldır -> sadece +1 borç
      await tester.tap(find.text("A'râf Sûresi, 206. Âyet"));
      await tester.pumpAndSettle();
      expect(find.text('Okudum, Borca Ekle (+1)'), findsOneWidget);

      await tester.tap(find.byKey(const Key('tilavet_prompt_borca_ekle')));
      await tester.pumpAndSettle();

      expect(promptResult?.choice, equals(TilavetExitChoice.borcaEkle));
      expect(promptResult?.debtCountToAdd, equals(1));
      expect(capturedRef.read(tilavetSecdesiDebtProvider), equals(1));
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('shows previous session recovery copy and adds zero debt when edaEttim selected', (tester) async {
      final secdes = [TilavetSecdesiData.getSecdeForPage(598)!];
      late WidgetRef capturedRef;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialSessionStateProvider.overrideWithValue(
              SessionState(
                sessions: [UserSession.defaultSession()],
                activeSessionId: UserSession.defaultSessionId,
                isLoading: false,
              ),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) {
                  capturedRef = ref;
                  return ElevatedButton(
                    onPressed: () async {
                      await promptAndApplyTilavetSecdesi(
                        context: context,
                        ref: ref,
                        secdes: secdes,
                        isMounted: () => true,
                        isPreviousSessionRecovery: true,
                      );
                    },
                    child: const Text('Recover'),
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Recover'));
      await tester.pumpAndSettle();

      expect(find.text('Son Oturumda Secde Âyeti Vardı'), findsOneWidget);
      expect(find.text('Önceki Oturum Hatırlatması'), findsOneWidget);

      await tester.tap(find.byKey(const Key('tilavet_prompt_eda_ettim')));
      await tester.pumpAndSettle();

      expect(capturedRef.read(tilavetSecdesiDebtProvider), equals(0));
    });
  });
}
