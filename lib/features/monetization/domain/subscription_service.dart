import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/network/kilerce_edge_auth.dart';
import '../../../core/network/kilerce_entitlement_gateway.dart';
import '../../profile/domain/user_profile_service.dart';
import 'admob_ad_service.dart';
import 'kilerce_pro_models.dart';
import 'monetization_models.dart';
import 'revenuecat_billing_service.dart';

export 'monetization_models.dart';

/// Facade coordinating Kilerce Pro entitlements, AdMob placements, rewarded passes, and contributions.
class SubscriptionService {
  static final SubscriptionService instance = SubscriptionService._internal();
  SubscriptionService._internal();

  static const String _keyAdFreeUntil = 'ad_free_until_timestamp_ms';
  static const String _keyTotalContributions = 'total_volunteer_contributions';
  static const String _keyScanCounter = 'total_scans_since_ad';
  static const String _keyIsTester = 'is_tester_user';
  static const String _keyIsPremium = RevenueCatBillingService.keyIsPremium;
  static const String _keyRedeemedPromoCodes = 'redeemed_promo_codes';
  static const String _keyRewardAdProgress = 'kilerce_reward_ad_progress_v1';
  static const String _keyRewardAdResetMs = 'kilerce_reward_ad_reset_ms_v1';
  static const String _keyRewardPassesDate = 'kilerce_reward_passes_date_v1';
  static const String _keyRewardPassesToday = 'kilerce_reward_passes_today_v1';

  static const int rewardAdsRequired = 3;
  static const int rewardProHours = 3;
  static const int maxDailyRewardPasses = 2;
  static const int contributionRewardThreshold = 5;
  static const bool allowTesterCodes = bool.fromEnvironment(
    'ALLOW_TESTER_CODES',
    defaultValue: false,
  );

  static const Set<String> _validTesterCodes = {
    'TESTER2026',
    'KAPALI2026',
    'KILERCE_TESTER',
  };
  static const Set<String> _validCampaignCodes = {
    'KILERCE2026',
    'KILERCE3GUN',
    'TEMIZMUTFAK',
  };

  KilerceEntitlementSnapshot? _latestCloudEntitlement;

  static bool get isPromoCodeUiEnabled => kIsWeb || !Platform.isIOS;
  static String get bannerAdUnitId => AdMobAdService.instance.bannerAdUnitId;
  static String get rewardedAdUnitId => AdMobAdService.instance.rewardedAdUnitId;
  static String get interstitialAdUnitId =>
      AdMobAdService.instance.interstitialAdUnitId;

  bool get isRewardedAdAvailable => AdMobAdService.instance.isRewardedAdAvailable;

  Future<void> initAdMob() => AdMobAdService.instance.initAdMob();
  void loadRewardedAd() => AdMobAdService.instance.loadRewardedAd();
  void loadInterstitialAd() => AdMobAdService.instance.loadInterstitialAd();

  Future<bool> showRewardedAd({required VoidCallback onRewardGranted}) async {
    final String appUserId = await KilerceEdgeAuth.getOrCreateAppUserId();
    return AdMobAdService.instance.showRewardedAd(
      appUserId: appUserId,
      onRewardGranted: onRewardGranted,
    );
  }

  Future<void> initRevenueCat() async {
    final String appUserId = await KilerceEdgeAuth.getOrCreateAppUserId();
    await RevenueCatBillingService.instance.initRevenueCat(appUserId: appUserId);
  }

  Future<bool> syncRevenueCatCustomerInfo() =>
      RevenueCatBillingService.instance.syncCustomerInfo();

  Future<Map<KilercePlanTier, String>> getLocalizedPlanPrices() =>
      RevenueCatBillingService.instance.getLocalizedPlanPrices();

  Future<PurchaseResult> purchaseProTier(KilercePlanTier tier) =>
      RevenueCatBillingService.instance.purchaseProTier(
        tier,
        onCloudSync: syncCloudEntitlement,
      );

  Future<PurchaseResult> restoreProPurchases() =>
      RevenueCatBillingService.instance.restoreProPurchases(
        onCloudSync: syncCloudEntitlement,
      );

  Future<bool> triggerRecipeDetailInterstitialIfDue({
    required bool isCustomRecipe,
  }) async {
    final bool adFree = await isAdFree();
    return AdMobAdService.instance.triggerRecipeDetailInterstitialIfDue(
      isAdFree: adFree,
      isCustomRecipe: isCustomRecipe,
    );
  }

  Future<void> triggerScanInterstitialIfDue() async {
    final bool adFree = await isAdFree();
    if (adFree) return;
    final prefs = await SharedPreferences.getInstance();
    final int scans = (prefs.getInt(_keyScanCounter) ?? 0) + 1;
    await prefs.setInt(_keyScanCounter, scans);
    await AdMobAdService.instance.triggerScanInterstitialIfDue(
      isAdFree: false,
      totalScans: scans,
    );
  }

  Future<bool> canScan() async => true;
  Future<void> consumeScan() => triggerScanInterstitialIfDue();

  Future<bool> isAdFree() async {
    if (RevenueCatBillingService.instance.isProActive ||
        (_latestCloudEntitlement?.isPro ?? false)) {
      return true;
    }
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_keyIsTester) == true ||
        prefs.getBool(_keyIsPremium) == true) {
      return true;
    }
    final int expireAt = prefs.getInt(_keyAdFreeUntil) ?? 0;
    return DateTime.now().millisecondsSinceEpoch < expireAt;
  }

  Future<bool> isPremium() => isAdFree();

  Future<Duration> getRemainingAdFreeDuration() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_keyIsTester) == true ||
        prefs.getBool(_keyIsPremium) == true) {
      return const Duration(days: 365);
    }
    final int expireAt = prefs.getInt(_keyAdFreeUntil) ?? 0;
    final int diff = expireAt - DateTime.now().millisecondsSinceEpoch;
    return diff <= 0 ? Duration.zero : Duration(milliseconds: diff);
  }

  Future<void> addAdFreeHours(int hours) => grantQuickAdFreeMinutes(hours * 60);

  Future<void> grantQuickAdFreeMinutes(int minutes) async {
    if (minutes <= 0) return;
    final prefs = await SharedPreferences.getInstance();
    final int now = DateTime.now().millisecondsSinceEpoch;
    final int currentExpire = prefs.getInt(_keyAdFreeUntil) ?? 0;
    final int baseTime = currentExpire > now ? currentExpire : now;
    await prefs.setInt(_keyAdFreeUntil, baseTime + (minutes * 60 * 1000));
  }

  static String _utcDateKey() =>
      DateTime.now().toUtc().toIso8601String().substring(0, 10);

  Future<int> getDailyRewardPassesUsed() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_keyRewardPassesDate) != _utcDateKey()) return 0;
    return (prefs.getInt(_keyRewardPassesToday) ?? 0)
        .clamp(0, maxDailyRewardPasses);
  }

  Future<({
    int progress,
    int required,
    bool unlockedPro3h,
    bool dailyLimitReached,
    int dailyPassesUsed,
    int dailyPassesLimit,
  })> recordRewardedAdStep() async {
    final prefs = await SharedPreferences.getInstance();
    final String today = _utcDateKey();
    final int passesUsed = prefs.getString(_keyRewardPassesDate) == today
        ? (prefs.getInt(_keyRewardPassesToday) ?? 0)
        : 0;
    if (passesUsed >= maxDailyRewardPasses) {
      return (progress: 0, required: rewardAdsRequired, unlockedPro3h: false, dailyLimitReached: true, dailyPassesUsed: passesUsed, dailyPassesLimit: maxDailyRewardPasses);
    }
    final int nowMs = DateTime.now().millisecondsSinceEpoch;
    final int resetMs = prefs.getInt(_keyRewardAdResetMs) ?? 0;
    final int current = (resetMs > 0 && resetMs <= nowMs) ? 0 : (prefs.getInt(_keyRewardAdProgress) ?? 0);
    final cloudSnap = await KilerceEntitlementGatewayBridge.current
        ?.recordRewardedAdStepOnCloud();
    if (cloudSnap != null) {
      return _applyCloudRewardStep(prefs, today, passesUsed, current, nowMs, cloudSnap);
    }

    final int next = current + 1;
    if (next >= rewardAdsRequired) {
      final int nextPasses = passesUsed + 1;
      await addAdFreeHours(rewardProHours);
      await prefs.setInt(_keyRewardAdProgress, 0);
      await prefs.setInt(_keyRewardAdResetMs, 0);
      await prefs.setString(_keyRewardPassesDate, today);
      await prefs.setInt(_keyRewardPassesToday, nextPasses);
      return (progress: 0, required: rewardAdsRequired, unlockedPro3h: true, dailyLimitReached: false, dailyPassesUsed: nextPasses, dailyPassesLimit: maxDailyRewardPasses);
    }
    await prefs.setInt(_keyRewardAdProgress, next);
    await prefs.setInt(_keyRewardAdResetMs, nowMs + (24 * 3600 * 1000));
    return (progress: next, required: rewardAdsRequired, unlockedPro3h: false, dailyLimitReached: false, dailyPassesUsed: passesUsed, dailyPassesLimit: maxDailyRewardPasses);
  }

  Future<({
    int progress,
    int required,
    bool unlockedPro3h,
    bool dailyLimitReached,
    int dailyPassesUsed,
    int dailyPassesLimit,
  })> _applyCloudRewardStep(
    SharedPreferences prefs,
    String today,
    int passesUsed,
    int current,
    int nowMs,
    KilerceEntitlementSnapshot cloudSnap,
  ) async {
    _latestCloudEntitlement = cloudSnap;
    await prefs.setString(_keyRewardPassesDate, today);
    await prefs.setInt(_keyRewardPassesToday, cloudSnap.dailyRewardPassesUsed);
    await prefs.setInt(_keyRewardAdProgress, cloudSnap.adProgress);
    await prefs.setInt(
      _keyRewardAdResetMs,
      cloudSnap.adProgress > 0 ? nowMs + (24 * 3600 * 1000) : 0,
    );
    if (cloudSnap.isPro && cloudSnap.proUntilMs > 0) {
      final currentUntil = prefs.getInt(_keyAdFreeUntil) ?? 0;
      if (cloudSnap.proUntilMs > currentUntil) {
        await prefs.setInt(_keyAdFreeUntil, cloudSnap.proUntilMs);
      }
    }
    final bool unlocked = cloudSnap.isPro &&
        cloudSnap.adProgress == 0 &&
        (cloudSnap.dailyRewardPassesUsed > passesUsed ||
            current + 1 >= rewardAdsRequired);
    final bool limitHit = !unlocked &&
        cloudSnap.dailyRewardPassesUsed >= cloudSnap.dailyRewardPassesLimit &&
        cloudSnap.adProgress == 0;
    return (
      progress: cloudSnap.adProgress,
      required: cloudSnap.adsRequired,
      unlockedPro3h: unlocked,
      dailyLimitReached: limitHit,
      dailyPassesUsed: cloudSnap.dailyRewardPassesUsed,
      dailyPassesLimit: cloudSnap.dailyRewardPassesLimit,
    );
  }

  Future<int> getRewardAdProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final int resetMs = prefs.getInt(_keyRewardAdResetMs) ?? 0;
    if (resetMs > 0 && resetMs <= DateTime.now().millisecondsSinceEpoch) return 0;
    return (prefs.getInt(_keyRewardAdProgress) ?? 0).clamp(0, rewardAdsRequired);
  }

  Future<KilerceEntitlementSnapshot> syncCloudEntitlement() async {
    final snap = await KilerceEntitlementGatewayBridge.current?.fetchEntitlement();
    final prefs = await SharedPreferences.getInstance();
    if (snap != null) {
      _latestCloudEntitlement = snap;
      await prefs.setString(_keyRewardPassesDate, _utcDateKey());
      await prefs.setInt(_keyRewardPassesToday, snap.dailyRewardPassesUsed);
      await prefs.setInt(_keyRewardAdProgress, snap.adProgress);
      if (snap.isPro && !snap.isLifetime && snap.proUntilMs > 0) {
        final currentUntil = prefs.getInt(_keyAdFreeUntil) ?? 0;
        if (snap.proUntilMs > currentUntil) {
          await prefs.setInt(_keyAdFreeUntil, snap.proUntilMs);
        }
      } else if (snap.isLifetime) {
        await prefs.setBool(_keyIsPremium, true);
      }
      return snap;
    }
    final bool localPro = await isAdFree();
    return KilerceEntitlementSnapshot(
      isPro: localPro,
      tier: localPro ? 'pro' : 'free',
      proUntilMs: prefs.getInt(_keyAdFreeUntil) ?? 0,
      adProgress: await getRewardAdProgress(),
      adsRequired: rewardAdsRequired,
      dailyRewardPassesUsed: await getDailyRewardPassesUsed(),
      dailyRewardPassesLimit: maxDailyRewardPasses,
    );
  }

  Future<ContributionRewardResult> rewardContribution() async {
    final prefs = await SharedPreferences.getInstance();
    final int count = (prefs.getInt(_keyTotalContributions) ?? 0) + 1;
    await prefs.setInt(_keyTotalContributions, count);
    await UserProfileService.instance.recordContribution();

    final badge = await getVolunteerBadge();
    final int cycleProgress = count % contributionRewardThreshold;
    final bool reachedMilestone = count > 0 && cycleProgress == 0;
    if (reachedMilestone) {
      await addAdFreeHours(24);
      return ContributionRewardResult(
        success: true,
        message: '🎉 Tebrikler! 5 ürün katkısına ulaştınız ve +24 Saat Reklamsız Kullanım aktifleşti! (${badge.title})',
        tier: UserSubscriptionTier.free,
        earnedScans: 999,
        currentPoints: count,
        reachedMilestone: true,
      );
    }
    final int remaining = contributionRewardThreshold - cycleProgress;
    return ContributionRewardResult(
      success: true,
      message: '📸 Katkınız kaydedildi ($cycleProgress/$contributionRewardThreshold Ürün). +24 Saat Reklamsız Kullanım için $remaining ürün daha kaldı! (${badge.title})',
      tier: UserSubscriptionTier.free,
      currentPoints: count,
    );
  }

  Future<int> getContributionCycleProgress() async =>
      (await getTotalContributions()) % contributionRewardThreshold;

  Future<int> getTotalContributions() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyTotalContributions) ?? 0;
  }

  Future<VolunteerBadgeInfo> getVolunteerBadge() async {
    final int total = await getTotalContributions();
    if (total >= 15) {
      return VolunteerBadgeInfo(rank: VolunteerDetectiveRank.gold, title: 'Altın Gıda Dedektifi', emoji: '🥇', totalContributions: total);
    } else if (total >= 5) {
      return VolunteerBadgeInfo(rank: VolunteerDetectiveRank.silver, title: 'Gümüş Gıda Dedektifi', emoji: '🥈', totalContributions: total);
    } else if (total >= 1) {
      return VolunteerBadgeInfo(rank: VolunteerDetectiveRank.bronze, title: 'Bronz Gıda Dedektifi', emoji: '🥉', totalContributions: total);
    }
    return VolunteerBadgeInfo(rank: VolunteerDetectiveRank.novice, title: 'Gıda Gönüllüsü', emoji: '🌱', totalContributions: total);
  }

  Future<int> getRemainingScans() async => 99999;
  Future<bool> isTester() async => (await SharedPreferences.getInstance()).getBool(_keyIsTester) ?? false;
  Future<void> activateTesterLicense({String? code}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsTester, true);
    await addAdFreeHours(365 * 24);
  }
  Future<void> deactivateTesterLicense() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsTester, false);
    await prefs.remove(_keyAdFreeUntil);
  }
  Future<UserSubscriptionTier> getSubscriptionTier() async => UserSubscriptionTier.free;
  Future<void> setSubscriptionTier(UserSubscriptionTier tier) async {}
  Future<void> addRewardScans(int count) => addAdFreeHours(6 * count);
  Future<int> getContributionPoints() => getTotalContributions();
  Future<List<String>> getGeneratedGiftCodes() async => [];
  Future<PurchaseResult> restorePurchases() => restoreProPurchases();
  Future<PurchaseResult> purchaseSubscriptionTier(UserSubscriptionTier tier, {dynamic package}) async =>
      PurchaseResult(success: false, message: 'Lütfen Pro paketlerinden birini seçin.');

  Future<PromoCodeRedeemResult> redeemPromoCode(
    String code, {
    bool? allowTesterOverride,
  }) async {
    final clean = code.trim().toUpperCase();
    if (clean.isEmpty) {
      return PromoCodeRedeemResult(status: PromoCodeStatus.invalid, message: 'Lütfen geçerli bir promosyon kodu girin.');
    }
    final bool testerEnabled = allowTesterOverride ?? (kDebugMode || allowTesterCodes);
    final bool isTesterCode = testerEnabled && _validTesterCodes.contains(clean);
    final bool isCampaignCode = _validCampaignCodes.contains(clean);
    if (!isTesterCode && !isCampaignCode) {
      return PromoCodeRedeemResult(status: PromoCodeStatus.invalid, message: 'Geçersiz veya süresi dolmuş promosyon kodu.');
    }

    final prefs = await SharedPreferences.getInstance();
    final redeemed = prefs.getStringList(_keyRedeemedPromoCodes) ?? <String>[];
    if (redeemed.contains(clean)) {
      return PromoCodeRedeemResult(status: PromoCodeStatus.alreadyRedeemed, message: 'Bu promosyon kodu bu cihazda daha önce kullanılmış.');
    }
    if (isTesterCode) {
      await activateTesterLicense(code: clean);
      await prefs.setStringList(_keyRedeemedPromoCodes, [...redeemed, clean]);
      final cloudSnap = await KilerceEntitlementGatewayBridge.current
          ?.redeemPromoCodeOnCloud(clean);
      if (cloudSnap != null) _latestCloudEntitlement = cloudSnap;
      return PromoCodeRedeemResult(status: PromoCodeStatus.success, message: '🧪 Tester Lisansı aktifleştirildi! 1 Yıl Boyunca Reklamsız Kullanım tanımlandı.');
    }
    await addAdFreeHours(72);
    await prefs.setStringList(_keyRedeemedPromoCodes, [...redeemed, clean]);
    final cloudSnap = await KilerceEntitlementGatewayBridge.current
        ?.redeemPromoCodeOnCloud(clean);
    if (cloudSnap != null) _latestCloudEntitlement = cloudSnap;
    return PromoCodeRedeemResult(status: PromoCodeStatus.success, message: '🎉 Promosyon kodu kabul edildi: +3 Gün (72 Saat) Reklamsız Kullanım eklendi!');
  }
}
