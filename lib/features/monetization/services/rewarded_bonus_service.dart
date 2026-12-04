import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/services/telemetry_service.dart';

enum RewardedBonusPlacement { timeoutExtraTime, atelierCoinGift }

/// DIP sözleşmesi: Canlı AdMob/UnityRewarded adaptörü veya sponsorsuz Kandil İkramı
/// adaptörü aynı arayüzle çalışır (üretimde test reklam kimliği bulundurulmaz).
abstract interface class RewardedAdGateway {
  bool get isExternalAdConfigured;

  Future<bool> presentOffer({
    required RewardedBonusPlacement placement,
    required bool isPlusActive,
  });
}

/// Harici reklam ağı yapılandırılmadığında veya Cühela Plus aktifken
/// kesintisiz ücretsiz ikram akışı sağlayan güvenli geçit.
class SponsorFreeRewardedGateway implements RewardedAdGateway {
  const SponsorFreeRewardedGateway({this.delay = Duration.zero});

  final Duration delay;

  @override
  bool get isExternalAdConfigured => false;

  @override
  Future<bool> presentOffer({
    required RewardedBonusPlacement placement,
    required bool isPlusActive,
  }) async {
    if (!isPlusActive && delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    return true;
  }
}

/// İsteğe bağlı ödüllü ek süre / günlük Akçe ikramı servisi.
/// Günde en fazla [maxDailyClaims] kez kullanılabilir; zorunlu reklam göstermez.
class RewardedBonusService {
  RewardedBonusService({
    required SharedPreferences sharedPreferences,
    this.gateway = const SponsorFreeRewardedGateway(
      delay: Duration(milliseconds: 350),
    ),
    this.telemetry = const NoopTelemetryService(),
  }) : _prefs = sharedPreferences;

  static const int maxDailyClaims = 3;
  static const int coinGiftAmount = 25;
  static const int timeoutBonusSeconds = 20;

  final SharedPreferences _prefs;
  final RewardedAdGateway gateway;
  final TelemetryService telemetry;

  String _key(String dateKey) => 'rewarded_claims_$dateKey';

  int claimsUsedToday(String dateKey) =>
      (_prefs.getInt(_key(dateKey)) ?? 0).clamp(0, maxDailyClaims);

  int remainingClaimsToday(String dateKey) =>
      (maxDailyClaims - claimsUsedToday(dateKey)).clamp(0, maxDailyClaims);

  bool canClaimToday(String dateKey) => remainingClaimsToday(dateKey) > 0;

  Future<bool> claimReward({
    required RewardedBonusPlacement placement,
    required String dateKey,
    required bool isPlusActive,
  }) async {
    final used = claimsUsedToday(dateKey);
    if (used >= maxDailyClaims) return false;

    final granted = await gateway.presentOffer(
      placement: placement,
      isPlusActive: isPlusActive,
    );
    if (!granted) return false;

    await _prefs.setInt(_key(dateKey), used + 1);
    telemetry.track('rewarded_claim', {
      'placement': placement.name,
      'plus': isPlusActive,
    });
    return true;
  }
}
