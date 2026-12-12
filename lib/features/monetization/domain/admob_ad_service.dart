import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'ad_consent_coordinator.dart';
import 'ad_frequency_policy.dart';

/// Manages AdMob initialization, UMP/ATT consent gating, retries, and frequency-capped ads.
class AdMobAdService {
  static final AdMobAdService instance = AdMobAdService._();
  AdMobAdService._();

  static const bool useTestAds = bool.fromEnvironment(
    'USE_TEST_ADS',
    defaultValue: false,
  );

  static const String prodAndroidBannerAdUnitId = String.fromEnvironment(
    'ADMOB_ANDROID_BANNER_ID',
    defaultValue: 'ca-app-pub-8040358402439788/3028398253',
  );
  static const String prodAndroidRewardedAdUnitId = String.fromEnvironment(
    'ADMOB_ANDROID_REWARDED_ID',
    defaultValue: '',
  );
  static const String prodAndroidInterstitialAdUnitId = String.fromEnvironment(
    'ADMOB_ANDROID_INTERSTITIAL_ID',
    defaultValue: '',
  );
  static const String prodIosBannerAdUnitId = String.fromEnvironment(
    'ADMOB_IOS_BANNER_ID',
    defaultValue: '',
  );
  static const String prodIosRewardedAdUnitId = String.fromEnvironment(
    'ADMOB_IOS_REWARDED_ID',
    defaultValue: '',
  );
  static const String prodIosInterstitialAdUnitId = String.fromEnvironment(
    'ADMOB_IOS_INTERSTITIAL_ID',
    defaultValue: '',
  );

  static const List<Duration> _retryBackoffs = [
    Duration(seconds: 5),
    Duration(seconds: 15),
    Duration(seconds: 45),
  ];

  final AdFrequencyPolicy frequencyPolicy = AdFrequencyPolicy();
  Future<void>? _initFuture;
  bool _initialized = false;
  bool _canRequestAds = false;

  RewardedAd? _rewardedAd;
  bool _isRewardedAdLoaded = false;
  int _rewardedRetryAttempt = 0;
  Timer? _rewardedRetryTimer;

  InterstitialAd? _interstitialAd;
  bool _isInterstitialAdLoaded = false;
  int _interstitialRetryAttempt = 0;
  Timer? _interstitialRetryTimer;

  static String _googleTestAdUnit(String suffix) {
    final String pubPrefix = ['ca', 'app', 'pub', '3940256099942544'].join('-');
    return '$pubPrefix/$suffix';
  }

  static String _resolveUnitId({
    required String prodAndroid,
    required String prodIos,
    required String testAndroidSuffix,
    required String testIosSuffix,
  }) {
    final bool isIos = !kIsWeb && Platform.isIOS;
    if (useTestAds || kDebugMode) {
      return _googleTestAdUnit(isIos ? testIosSuffix : testAndroidSuffix);
    }
    return (isIos ? prodIos : prodAndroid).trim();
  }

  String get bannerAdUnitId => _resolveUnitId(
        prodAndroid: prodAndroidBannerAdUnitId,
        prodIos: prodIosBannerAdUnitId,
        testAndroidSuffix: '6300978111',
        testIosSuffix: '2934735716',
      );

  String get rewardedAdUnitId => _resolveUnitId(
        prodAndroid: prodAndroidRewardedAdUnitId,
        prodIos: prodIosRewardedAdUnitId,
        testAndroidSuffix: '5224354917',
        testIosSuffix: '1712485313',
      );

  String get interstitialAdUnitId => _resolveUnitId(
        prodAndroid: prodAndroidInterstitialAdUnitId,
        prodIos: prodIosInterstitialAdUnitId,
        testAndroidSuffix: '1033173712',
        testIosSuffix: '4411468910',
      );

  bool get isRewardedAdAvailable => _isRewardedAdLoaded && _rewardedAd != null;
  bool get isInterstitialAdAvailable =>
      _isInterstitialAdLoaded && _interstitialAd != null;
  bool get canLoadBannerAd =>
      !kIsWeb && _initialized && _canRequestAds && bannerAdUnitId.isNotEmpty;

  Future<void> initAdMob() {
    return _initFuture ??= _runInit();
  }

  Future<void> _runInit() async {
    if (kIsWeb) return;
    try {
      final bool allowed =
          await AdConsentCoordinator.instance.gatherConsentAndCheckCanRequestAds();
      _canRequestAds = allowed;
      if (!allowed) return;
      await MobileAds.instance.initialize();
      _initialized = true;
      loadRewardedAd();
      loadInterstitialAd();
    } catch (e) {
      debugPrint('AdMobAdService init error: $e');
    }
  }

  Future<bool> ensureReadyForBanner() async {
    if (kIsWeb || _initFuture == null) return false;
    try {
      await _initFuture;
    } catch (e) {
      debugPrint('AdMobAdService banner wait error: $e');
      return false;
    }
    return canLoadBannerAd;
  }

  void loadRewardedAd() {
    final String unitId = rewardedAdUnitId;
    if (kIsWeb || !_initialized || !_canRequestAds || unitId.isEmpty) return;
    _rewardedRetryTimer?.cancel();
    RewardedAd.load(
      adUnitId: unitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          _isRewardedAdLoaded = true;
          _rewardedRetryAttempt = 0;
        },
        onAdFailedToLoad: (error) {
          _rewardedAd = null;
          _isRewardedAdLoaded = false;
          _scheduleRetry(
            attempt: _rewardedRetryAttempt++,
            assignTimer: (t) => _rewardedRetryTimer = t,
            onRetry: loadRewardedAd,
          );
        },
      ),
    );
  }

  void loadInterstitialAd() {
    final String unitId = interstitialAdUnitId;
    if (kIsWeb || !_initialized || !_canRequestAds || unitId.isEmpty) return;
    _interstitialRetryTimer?.cancel();
    InterstitialAd.load(
      adUnitId: unitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isInterstitialAdLoaded = true;
          _interstitialRetryAttempt = 0;
        },
        onAdFailedToLoad: (error) {
          _interstitialAd = null;
          _isInterstitialAdLoaded = false;
          _scheduleRetry(
            attempt: _interstitialRetryAttempt++,
            assignTimer: (t) => _interstitialRetryTimer = t,
            onRetry: loadInterstitialAd,
          );
        },
      ),
    );
  }

  void _scheduleRetry({
    required int attempt,
    required void Function(Timer) assignTimer,
    required VoidCallback onRetry,
  }) {
    if (attempt >= _retryBackoffs.length) return;
    assignTimer(Timer(_retryBackoffs[attempt], onRetry));
  }

  Future<bool> showRewardedAd({
    required String appUserId,
    required VoidCallback onRewardGranted,
  }) async {
    final RewardedAd? ad = _rewardedAd;
    if (ad == null || !_isRewardedAdLoaded) return false;

    _rewardedAd = null;
    _isRewardedAdLoaded = false;
    try {
      await ad.setServerSideOptions(
        ServerSideVerificationOptions(userId: appUserId),
      );
    } catch (e) {
      debugPrint('SSV options attach skipped: $e');
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (shownAd) {
        shownAd.dispose();
        loadRewardedAd();
      },
      onAdFailedToShowFullScreenContent: (shownAd, error) {
        shownAd.dispose();
        loadRewardedAd();
      },
    );

    await ad.show(
      onUserEarnedReward: (_, _) => onRewardGranted(),
    );
    return true;
  }

  Future<bool> triggerRecipeDetailInterstitialIfDue({
    required bool isAdFree,
    required bool isCustomRecipe,
  }) async {
    if (!frequencyPolicy.shouldShowForRecipeDetail(
      isAdFree: isAdFree,
      isCustomRecipe: isCustomRecipe,
    )) {
      return false;
    }
    return _showLoadedInterstitial();
  }

  Future<bool> triggerScanInterstitialIfDue({
    required bool isAdFree,
    required int totalScans,
  }) async {
    if (!frequencyPolicy.shouldShowForScan(
      isAdFree: isAdFree,
      totalScans: totalScans,
    )) {
      return false;
    }
    return _showLoadedInterstitial();
  }

  Future<bool> _showLoadedInterstitial() async {
    final InterstitialAd? ad = _interstitialAd;
    if (ad == null || !_isInterstitialAdLoaded) {
      loadInterstitialAd();
      return false;
    }
    _interstitialAd = null;
    _isInterstitialAdLoaded = false;
    frequencyPolicy.markInterstitialShown();

    final Completer<void> closed = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (shownAd) {
        shownAd.dispose();
        loadInterstitialAd();
        if (!closed.isCompleted) closed.complete();
      },
      onAdFailedToShowFullScreenContent: (shownAd, error) {
        shownAd.dispose();
        loadInterstitialAd();
        if (!closed.isCompleted) closed.complete();
      },
    );

    await ad.show();
    await closed.future.timeout(const Duration(seconds: 45), onTimeout: () {});
    return true;
  }

  void dispose() {
    _rewardedRetryTimer?.cancel();
    _rewardedRetryTimer = null;
    _interstitialRetryTimer?.cancel();
    _interstitialRetryTimer = null;
    _rewardedAd?.dispose();
    _rewardedAd = null;
    _interstitialAd?.dispose();
    _interstitialAd = null;
  }
}
