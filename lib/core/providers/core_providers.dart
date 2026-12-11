import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/models/cloud_models.dart';
import '../../data/models/group_models.dart';
import '../../data/models/league_models.dart';
import '../../data/repositories/dictionary_repository.dart';
import '../../data/repositories/level_repository.dart';
import '../../data/repositories/progress_repository.dart';
import '../../data/services/cloud_account_service.dart';
import '../../data/services/cloud_sync_service.dart';
import '../../data/services/content_sync_service.dart';
import '../../data/services/daily_challenge_generator.dart';
import '../../data/services/duel_room_service.dart';
import '../../data/services/http_cloud_account_service.dart';
import '../../data/services/oauth_token_provider.dart';
import '../../data/services/session_board_generator.dart';
import '../../data/services/study_group_service.dart';
import '../../features/daily_challenge/domain/challenge_invite.dart';
import '../../features/daily_challenge/data/daily_session_ledger.dart';
import '../../features/dictionary/data/srs_repository.dart';
import '../../features/monetization/services/cloud_entitlement_client.dart';
import '../../features/monetization/services/cuhela_monetization_service.dart';
import '../../features/monetization/services/rewarded_bonus_service.dart';
import '../../features/release_notes/domain/release_notes_catalog.dart';
import '../services/deep_link_service.dart';
import '../services/offline_audio_pack_service.dart';
import '../services/profile_avatar_service.dart';
import '../services/push_notification_service.dart';
import '../services/quote_share_service.dart';
import '../services/reminder_notification_service.dart';
import '../services/review_prompt_service.dart';
import '../services/sound_service.dart';
import '../services/telemetry_service.dart';
import '../services/voice_narration_service.dart';
import '../config/cloud_config.dart';

const String kCuhelaPortalBaseUrl = 'https://mehmetfethioglu.github.io/cuhela';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw StateError('sharedPreferencesProvider must be overridden in ProviderScope.');
});

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final contentSyncServiceProvider = Provider<ContentSyncService>((ref) {
  return CloudContentSyncService(
    sharedPreferences: ref.watch(sharedPreferencesProvider),
    httpClient: ref.watch(httpClientProvider),
    cloudConfig: CloudConfig.production,
  );
});

final cloudSyncServiceProvider = Provider<CloudSyncService>((ref) {
  return HttpCloudSyncService(
    sharedPreferences: ref.watch(sharedPreferencesProvider),
    httpClient: ref.watch(httpClientProvider),
    cloudConfig: CloudConfig.production,
  );
});

final oauthTokenProvider = Provider<OAuthTokenProvider>((ref) {
  return DeviceOAuthTokenProvider(cloudConfig: CloudConfig.production);
});

final cloudAccountServiceProvider = Provider<CloudAccountService>((ref) {
  final cloudSync = ref.watch(cloudSyncServiceProvider);
  if (!cloudSync.isEnabled) {
    return const NoopCloudAccountService();
  }
  return HttpCloudAccountService(
    sharedPreferences: ref.watch(sharedPreferencesProvider),
    httpClient: ref.watch(httpClientProvider),
    cloudSyncService: cloudSync,
    oauthTokenProvider: ref.watch(oauthTokenProvider),
    cloudConfig: CloudConfig.production,
  );
});

final dictionaryRepositoryProvider = Provider<DictionaryRepository>((ref) {
  return AssetDictionaryRepository();
});

final srsRepositoryProvider = Provider<SrsRepository>((ref) {
  return SrsRepository(ref.watch(sharedPreferencesProvider));
});

final levelRepositoryProvider = Provider<LevelRepository>((ref) {
  final contentSync = ref.watch(contentSyncServiceProvider);
  return AssetLevelRepository(
    corpusFileResolver: contentSync.cachedCorpusFile,
    corpusVersionResolver: () => contentSync.cachedCorpusVersion,
  );
});

final sessionBoardGeneratorProvider = Provider<SessionBoardGenerator>((ref) {
  return const SessionBoardGenerator();
});

final dailyChallengeGeneratorProvider =
    Provider<DailyChallengeGenerator>((ref) {
  return const DailyChallengeGenerator();
});

final dailySessionLedgerProvider = Provider<DailySessionLedger>((ref) {
  return DailySessionLedger(ref.watch(sharedPreferencesProvider));
});

final progressRepositoryProvider = Provider<ProgressRepository>((ref) {
  return SharedPreferencesProgressRepository(
    ref.watch(sharedPreferencesProvider),
  );
});

final quoteShareServiceProvider = Provider<QuoteShareService>((ref) {
  return NativeQuoteShareService();
});

final soundServiceProvider = Provider<SoundService>((ref) {
  final service = AudioPlayersSoundService();
  ref.onDispose(service.dispose);
  return service;
});

final voiceNarrationServiceProvider = Provider<VoiceNarrationService>((ref) {
  final service = CloudVoiceNarrationService(
    httpClient: ref.watch(httpClientProvider),
    cloudConfig: CloudConfig.production,
  );
  ref.onDispose(service.dispose);
  return service;
});

final offlineAudioPackServiceProvider = Provider<OfflineAudioPackService>((ref) {
  return OfflineAudioPackService(
    voiceService: ref.watch(voiceNarrationServiceProvider),
  );
});

final playerNicknameProvider = StateProvider<String>((ref) {
  return ref.watch(cloudSyncServiceProvider).identity.nickname;
});

final profileAvatarServiceProvider = Provider<ProfileAvatarService>((ref) {
  return DeviceProfileAvatarService();
});

final cloudEntitlementClientProvider = Provider<CloudEntitlementClient>((ref) {
  final cloudSync = ref.watch(cloudSyncServiceProvider);
  if (!cloudSync.isEnabled) {
    return const NoopCloudEntitlementClient();
  }
  return HttpCloudEntitlementClient(
    httpClient: ref.watch(httpClientProvider),
    cloudSyncService: cloudSync,
    cloudConfig: CloudConfig.production,
  );
});

final monetizationServiceProvider = Provider<CuhelaMonetizationService>((ref) {
  final service = StoreCuhelaMonetizationService(
    sharedPreferences: ref.watch(sharedPreferencesProvider),
    cloudClient: ref.watch(cloudEntitlementClientProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});

bool get _isFlutterTestEnv =>
    !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

final telemetryServiceProvider = Provider<TelemetryService>((ref) {
  if (_isFlutterTestEnv) return const NoopTelemetryService();
  final cloudSync = ref.watch(cloudSyncServiceProvider);
  final service = CloudTelemetryService(
    httpClient: ref.watch(httpClientProvider),
    cloudConfig: CloudConfig.production,
    playerIdResolver: () => cloudSync.identity.playerId,
    appVersion: '$kCurrentAppVersion+$kCurrentBuildNumber',
    platformLabel: kIsWeb ? 'web' : defaultTargetPlatform.name,
  );
  ref.onDispose(service.dispose);
  return service;
});

final reminderNotificationServiceProvider =
    Provider<ReminderNotificationService>((ref) {
  if (_isFlutterTestEnv) return const NoopReminderNotificationService();
  return LocalReminderNotificationService();
});

final pushNotificationServiceProvider =
    Provider<PushNotificationService>((ref) {
  if (_isFlutterTestEnv) return const NoopPushNotificationService();
  final cloudSync = ref.watch(cloudSyncServiceProvider);
  if (!cloudSync.isEnabled) return const NoopPushNotificationService();
  final service = FcmPushNotificationService(
    httpClient: ref.watch(httpClientProvider),
    cloudSyncService: cloudSync,
    cloudConfig: CloudConfig.production,
  );
  ref.onDispose(service.dispose);
  return service;
});

final reviewPromptServiceProvider = Provider<ReviewPromptService>((ref) {
  if (_isFlutterTestEnv) return const NoopReviewPromptService();
  return StoreReviewPromptService(
    sharedPreferences: ref.watch(sharedPreferencesProvider),
    telemetry: ref.watch(telemetryServiceProvider),
  );
});

final rewardedBonusServiceProvider = Provider<RewardedBonusService>((ref) {
  return RewardedBonusService(
    sharedPreferences: ref.watch(sharedPreferencesProvider),
    gateway: const SponsorFreeRewardedGateway(delay: Duration.zero),
    telemetry: ref.watch(telemetryServiceProvider),
  );
});

final deepLinkServiceProvider = Provider<DeepLinkService>((ref) {
  if (_isFlutterTestEnv) return const NoopDeepLinkService();
  final service = MethodChannelDeepLinkService();
  ref.onDispose(service.dispose);
  return service;
});

final pendingChallengeInviteProvider =
    StateProvider<ChallengeInvite?>((ref) => null);

final todayLeaderboardProvider =
    FutureProvider.autoDispose.family<DailyLeaderboardSummary?, String>(
  (ref, dateKey) {
    return ref.watch(cloudSyncServiceProvider).fetchDailyLeaderboard(
          dateKey: dateKey,
        );
  },
);

final scopedLeaderboardProvider = FutureProvider.autoDispose
    .family<DailyLeaderboardSummary?, ({String dateKey, String scope})>(
  (ref, args) {
    return ref.watch(cloudSyncServiceProvider).fetchDailyLeaderboard(
          dateKey: args.dateKey,
          scope: args.scope,
        );
  },
);

final weeklyLeagueProvider =
    FutureProvider.autoDispose.family<WeeklyLeagueSummary?, String>(
  (ref, dateKey) {
    return ref.watch(cloudSyncServiceProvider).fetchWeeklyLeague(
          dateKey: dateKey,
        );
  },
);

final studyGroupServiceProvider = Provider<StudyGroupService>((ref) {
  final cloudSync = ref.watch(cloudSyncServiceProvider);
  if (!cloudSync.isEnabled) return const NoopStudyGroupService();
  return HttpStudyGroupService(
    httpClient: ref.watch(httpClientProvider),
    cloudSyncService: cloudSync,
    cloudConfig: CloudConfig.production,
  );
});

final myStudyGroupsProvider =
    FutureProvider.autoDispose.family<List<StudyGroupSummary>, String>(
  (ref, dateKey) {
    return ref.watch(studyGroupServiceProvider).fetchMyGroups(dateKey);
  },
);

final dailyLeaderboardProvider = FutureProvider.autoDispose
    .family<DailyLeaderboardSummary?, ({String dateKey, int score, int elapsedMs})>(
  (ref, args) {
    final cloudSync = ref.watch(cloudSyncServiceProvider);
    return cloudSync.submitAndFetchDailyLeaderboard(
      dateKey: args.dateKey,
      score: args.score,
      elapsedMs: args.elapsedMs,
    );
  },
);

final duelRoomServiceProvider = Provider<DuelRoomService>((ref) {
  final cloudSync = ref.watch(cloudSyncServiceProvider);
  if (!cloudSync.isEnabled) {
    return const NoopDuelRoomService();
  }
  return HttpDuelRoomService(
    httpClient: ref.watch(httpClientProvider),
    cloudSyncService: cloudSync,
    cloudConfig: CloudConfig.production,
  );
});

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier(this._repository) : super(_repository.loadThemeMode());

  final ProgressRepository _repository;

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    await _repository.saveThemeMode(mode);
  }
}

final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier(ref.watch(progressRepositoryProvider));
});

final bootstrapProvider = FutureProvider<void>((ref) async {
  final levels = ref.watch(levelRepositoryProvider);
  final dictionary = ref.watch(dictionaryRepositoryProvider);
  final contentSync = ref.watch(contentSyncServiceProvider);

  await Future.wait([
    levels.ensureLoaded(),
    dictionary.ensureLoaded(),
  ]);

  unawaited(
    contentSync.checkForUpdate().then((result) async {
      if (result.status == CorpusUpdateStatus.updated) {
        await levels.reloadFromCache();
      }
    }),
  );
});
