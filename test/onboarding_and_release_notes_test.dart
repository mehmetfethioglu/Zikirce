import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lugat/core/providers/core_providers.dart';
import 'package:lugat/core/services/sound_service.dart';
import 'package:lugat/core/theme/app_theme.dart';
import 'package:lugat/data/models/cloud_models.dart';
import 'package:lugat/data/models/dictionary_entry.dart';
import 'package:lugat/data/models/player_progress.dart';
import 'package:lugat/data/models/puzzle_level.dart';
import 'package:lugat/data/repositories/dictionary_repository.dart';
import 'package:lugat/data/repositories/level_repository.dart';
import 'package:lugat/data/repositories/progress_repository.dart';
import 'package:lugat/data/services/cloud_account_service.dart';
import 'package:lugat/data/services/cloud_sync_service.dart';
import 'package:lugat/features/lobby/presentation/screens/home_lobby_screen.dart';
import 'package:lugat/features/monetization/services/cuhela_monetization_service.dart';
import 'package:lugat/features/onboarding/presentation/screens/welcome_onboarding_screen.dart';
import 'package:lugat/features/progress/state/progress_controller.dart';
import 'package:lugat/features/release_notes/domain/release_notes_catalog.dart';
import 'package:lugat/features/stats/presentation/screens/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestLevelRepo implements LevelRepository {
  final _packs = const [
    QuotePack(
      id: 'rn_sozler',
      title: 'Sözler',
      subtitle: 'İman ve Kur\'an hakikatleri',
      authorGroup: 'Bediüzzaman Said Nursî',
      price: 0,
      iconName: 'auto_stories',
      accentHex: '#2A6B5C',
    ),
  ];

  final _levels = [
    PuzzleLevel(
      id: 1,
      packId: 'rn_sozler',
      tier: 1,
      author: 'Bediüzzaman Said Nursî',
      source: 'Birinci Söz',
      template: 'Güzel {0}.',
      letters: const [],
      rows: 0,
      cols: 0,
      words: const [
        PlacedWord(
          index: 0,
          word: 'KALEM',
          display: 'Kalem',
          surface: 'kalem',
          clue: 'Yazı yazmaya yarayan araç',
          row: 0,
          col: 0,
        ),
      ],
    ),
  ];

  @override
  List<QuotePack> get packs => _packs;
  @override
  List<PuzzleLevel> levelsInPack(String packId) => _levels;
  @override
  QuotePack? packById(String id) => _packs.firstOrNull;
  @override
  int get corpusVersion => 4;
  @override
  Future<void> reloadFromCache() async {}
  @override
  Future<void> ensureLoaded() async {}
  @override
  PuzzleLevel getDailyLevel(DateTime date) => _levels.first;
  @override
  PuzzleLevel getLevel(int id) => _levels.first;
  @override
  List<PuzzleLevel> get levels => _levels;
}

class _FakeOnboardingAccountService implements CloudAccountService {
  _FakeOnboardingAccountService(this.nextResult);

  final CloudAuthResult nextResult;

  @override
  CloudAccountStatus get cachedStatus => const CloudAccountStatus();

  @override
  Future<CloudAccountStatus> fetchAccountStatus() async => cachedStatus;

  @override
  Future<RecoveryCodeResult> generateRecoveryCode(
    PlayerProgress localProgress,
  ) async =>
      const RecoveryCodeResult();

  @override
  Future<CloudAuthResult> linkOrRestoreWithOAuth(
    AuthProviderType provider,
    PlayerProgress localProgress,
  ) async =>
      nextResult;

  @override
  Future<CloudAuthResult> restoreWithRecoveryCode(String rawCode) async =>
      nextResult;

  @override
  bool supportsOAuthProvider(AuthProviderType provider) => true;

  @override
  Future<bool> unlinkProvider(AuthProviderType provider) async => true;

  @override
  Future<CloudAccountDeleteResult> deleteAccount() async =>
      const CloudAccountDeleteResult(ok: true, message: 'deleted');
}

class _TestDictRepo implements DictionaryRepository {
  @override
  Future<void> ensureLoaded() async {}
  @override
  List<DictionaryEntry> entriesStartingWith(String normalizedLetter) => const [];
  @override
  List<DictionaryEntry> findRelated(DictionaryEntry entry, {int limit = 4}) =>
      const [];
  @override
  List<DictionaryEntry> getAll({int limit = 200}) => const [];
  @override
  List<DictionaryEntry> getRandomDistractors(String excludeKey, int count) =>
      const [];
  @override
  DictionaryEntry? lookup(String normalizedKey) => null;
  @override
  List<DictionaryEntry> search(String query, {int limit = 100}) => const [];
  @override
  int get totalCount => 0;
}

void main() {
  testWidgets(
    'Multi-step onboarding walks all 3 slides on 360x640 without overflow and sets lastSeenReleaseVersion',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      late ProviderContainer container;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            soundServiceProvider.overrideWithValue(const NoopSoundService()),
            cloudSyncServiceProvider.overrideWithValue(const NoopCloudSyncService()),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              container = ProviderScope.containerOf(context);
              return MaterialApp(
                theme: AppTheme.light(),
                home: const WelcomeOnboardingScreen(),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('İlim Yolculuğuna Hoş Geldin'), findsOneWidget);
      await tester.tap(find.byKey(const Key('onboarding_next_button')));
      await tester.pumpAndSettle();

      expect(find.text('İlk Vecizeni Tamamla'), findsOneWidget);
      await tester.tap(find.byKey(const Key('onboarding_next_button')));
      await tester.pumpAndSettle();

      expect(find.text('27 Soru & Haftalık Lig'), findsOneWidget);
      await tester.tap(find.byKey(const Key('onboarding_next_button')));
      await tester.pumpAndSettle();

      expect(find.text('Oyuncu Adını Belirle'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Seyyah');
      await tester.tap(find.text('Oyuna Başla'));
      await tester.pumpAndSettle();

      final progress = container.read(progressControllerProvider).progress;
      expect(progress.hasSeenOnboarding, isTrue);
      expect(progress.lastSeenReleaseVersion, kCurrentAppVersion);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Returning user from v4.4.0 sees v4.5.0 Release Notes sheet once on HomeLobbyScreen',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = SharedPreferencesProgressRepository(prefs);
      await repo.saveProgress(
        PlayerProgress.initial().copyWith(
          hasSeenOnboarding: true,
          lastSeenReleaseVersion: '4.4.0',
        ),
      );

      late ProviderContainer container;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            levelRepositoryProvider.overrideWithValue(_TestLevelRepo()),
            dictionaryRepositoryProvider.overrideWithValue(_TestDictRepo()),
            soundServiceProvider.overrideWithValue(const NoopSoundService()),
            cloudSyncServiceProvider.overrideWithValue(const NoopCloudSyncService()),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              container = ProviderScope.containerOf(context);
              return MaterialApp(
                theme: AppTheme.light(),
                home: const Scaffold(body: HomeLobbyScreen()),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('v$kCurrentAppVersion • Yenilikler'), findsOneWidget);
      expect(find.text(ReleaseNotesCatalog.latest.headline), findsOneWidget);

      await tester.tap(find.byKey(const Key('release_notes_close_button')));
      await tester.pumpAndSettle();

      expect(find.text('v$kCurrentAppVersion • Yenilikler'), findsNothing);
      expect(
        container.read(progressControllerProvider).progress.lastSeenReleaseVersion,
        kCurrentAppVersion,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'SettingsScreen shows v4.5.0, opens release history & replays onboarding tour',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            soundServiceProvider.overrideWithValue(const NoopSoundService()),
            cloudSyncServiceProvider.overrideWithValue(const NoopCloudSyncService()),
            monetizationServiceProvider.overrideWithValue(
              const NoopCuhelaMonetizationService(),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Cühela v$kCurrentAppVersion'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Cühela v$kCurrentAppVersion'), findsOneWidget);

      final notesTile = find.text('Sürüm Notları');
      await tester.scrollUntilVisible(
        notesTile,
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(notesTile);
      await tester.pumpAndSettle();

      expect(find.text('v$kCurrentAppVersion • Yenilikler'), findsOneWidget);
      expect(find.text('v4.4.0'), findsOneWidget);

      await tester.tap(find.byKey(const Key('release_notes_close_button')));
      await tester.pumpAndSettle();

      final tourTile = find.text('Karşılama Turu');
      await tester.ensureVisible(tourTile);
      await tester.tap(tourTile);
      await tester.pumpAndSettle();

      expect(find.text('İlim Yolculuğuna Hoş Geldin'), findsOneWidget);
      expect(find.text('Kapat'), findsOneWidget);
      await tester.tap(find.text('Kapat'));
      await tester.pumpAndSettle();

      expect(find.text('Ayarlar'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Onboarding offers Google & Apple sign-in and auto-restores existing cloud backup cleanly on 360x640',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final restoredJson = PlayerProgress.initial()
          .copyWith(coins: 890, streakDays: 5)
          .toJson();
      final accountSvc = _FakeOnboardingAccountService(
        CloudAuthResult(
          status: CloudAuthActionStatus.restored,
          provider: AuthProviderType.google,
          restoredNickname: 'mehmetfethioglu',
          restoredProgressJson: restoredJson,
        ),
      );

      late ProviderContainer container;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            soundServiceProvider.overrideWithValue(const NoopSoundService()),
            cloudSyncServiceProvider.overrideWithValue(const NoopCloudSyncService()),
            cloudAccountServiceProvider.overrideWithValue(accountSvc),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              container = ProviderScope.containerOf(context);
              return MaterialApp(
                theme: AppTheme.light(),
                home: const WelcomeOnboardingScreen(),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('onboarding_skip_button')));
      await tester.pumpAndSettle();

      final googleBtn = find.byKey(const Key('onboarding_google_signin_button'));
      final appleBtn = find.byKey(const Key('onboarding_apple_signin_button'));
      expect(googleBtn, findsOneWidget);
      expect(appleBtn, findsOneWidget);

      await tester.ensureVisible(googleBtn);
      await tester.tap(googleBtn);
      await tester.pumpAndSettle();

      final progress = container.read(progressControllerProvider).progress;
      expect(progress.hasSeenOnboarding, isTrue);
      expect(progress.coins, 890);
      expect(progress.streakDays, 5);
      expect(container.read(playerNicknameProvider), 'mehmetfethioglu');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Onboarding links Apple account when no backup exists and lets new user finish with nickname',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final accountSvc = _FakeOnboardingAccountService(
        const CloudAuthResult(
          status: CloudAuthActionStatus.linked,
          provider: AuthProviderType.apple,
        ),
      );

      late ProviderContainer container;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            soundServiceProvider.overrideWithValue(const NoopSoundService()),
            cloudSyncServiceProvider.overrideWithValue(const NoopCloudSyncService()),
            cloudAccountServiceProvider.overrideWithValue(accountSvc),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              container = ProviderScope.containerOf(context);
              return MaterialApp(
                theme: AppTheme.light(),
                home: const WelcomeOnboardingScreen(),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('onboarding_skip_button')));
      await tester.pumpAndSettle();

      final appleBtn = find.byKey(const Key('onboarding_apple_signin_button'));
      await tester.ensureVisible(appleBtn);
      await tester.tap(appleBtn);
      await tester.pumpAndSettle();

      expect(find.text('Apple hesabı bağlandı ✓'), findsOneWidget);
      expect(container.read(progressControllerProvider).progress.hasSeenOnboarding, isFalse);

      await tester.enterText(find.byType(TextField), 'YeniOkur');
      await tester.tap(find.text('Oyuna Başla'));
      await tester.pumpAndSettle();

      expect(container.read(progressControllerProvider).progress.hasSeenOnboarding, isTrue);
      expect(container.read(playerNicknameProvider), 'YeniOkur');
      expect(tester.takeException(), isNull);
    },
  );
}
