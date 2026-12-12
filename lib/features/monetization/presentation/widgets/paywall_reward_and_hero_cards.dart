import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/subscription_service.dart';

/// Top hero banner and active Pro / free plan status card on [PaywallScreen].
class PaywallHeroStatusCard extends StatelessWidget {
  final String? reasonMessage;
  final bool isCurrentlyAdFree;
  final String formattedDuration;
  final VolunteerBadgeInfo badgeInfo;

  const PaywallHeroStatusCard({
    super.key,
    required this.reasonMessage,
    required this.isCurrentlyAdFree,
    required this.formattedDuration,
    required this.badgeInfo,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final textPrimary = context.textPrimaryColor;
    final textSecondary = context.textSecondaryColor;
    final borderColor = context.cardBorderColor;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.primaryEmerald.withValues(alpha: isDark ? 0.16 : 0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.primaryEmerald.withValues(alpha: isDark ? 0.45 : 0.3),
            ),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.workspace_premium_rounded, color: AppColors.primaryEmerald, size: 16),
              SizedBox(width: 6),
              Flexible(
                child: Text(
                  'KİLERCE PRO & ÖDÜL MERKEZİ',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.primaryEmerald,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          '23.933+ Tarifin Tamamını Açın',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: textPrimary,
            fontSize: 21,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          reasonMessage?.trim().isNotEmpty == true
              ? reasonMessage!
              : 'Sınırsız adım adım tarifler, kiler eşleştirme ve reklamsız deneyim için reklam izleyin veya Pro plan seçin.',
          textAlign: TextAlign.center,
          style: TextStyle(color: textSecondary, fontSize: 12.5, height: 1.4),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isCurrentlyAdFree
                ? AppColors.primaryEmerald.withValues(alpha: 0.12)
                : (isDark ? AppColors.amoledSurface : const Color(0xFFF8FAFC)),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isCurrentlyAdFree
                  ? AppColors.primaryEmerald.withValues(alpha: 0.45)
                  : borderColor,
            ),
          ),
          child: Row(
            children: [
              Icon(
                isCurrentlyAdFree ? Icons.verified_rounded : Icons.shield_outlined,
                color: isCurrentlyAdFree ? AppColors.primaryEmerald : AppColors.cautionGold,
                size: 26,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isCurrentlyAdFree ? 'Pro Erişimi Aktif' : 'Mevcut Plan',
                      style: TextStyle(color: textSecondary, fontSize: 11.5),
                    ),
                    Text(
                      formattedDuration,
                      style: TextStyle(
                        color: isCurrentlyAdFree ? AppColors.primaryEmerald : textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${badgeInfo.emoji} ${badgeInfo.totalContributions}',
                style: TextStyle(color: textSecondary, fontWeight: FontWeight.w700, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Rewarded ad options: 3 ads -> 3h Pro pass + quick 1-ad -> +30 min ad-free unlock.
class PaywallRewardAdCard extends StatelessWidget {
  final bool isLoading;
  final int adProgress;
  final int dailyPassesUsed;
  final int dailyPassesLimit;
  final VoidCallback onWatchThreeAds;
  final VoidCallback onWatchQuickAd;

  const PaywallRewardAdCard({
    super.key,
    required this.isLoading,
    required this.adProgress,
    required this.dailyPassesUsed,
    required this.dailyPassesLimit,
    required this.onWatchThreeAds,
    required this.onWatchQuickAd,
  });

  @override
  Widget build(BuildContext context) {
    final textPrimary = context.textPrimaryColor;
    final textSecondary = context.textSecondaryColor;

    return Column(
      children: [
        InkWell(
          onTap: isLoading ? null : onWatchThreeAds,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.cautionGold.withValues(alpha: 0.16),
                  AppColors.primaryEmerald.withValues(alpha: 0.10),
                ],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.cautionGold.withValues(alpha: 0.5), width: 1.3),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.play_circle_filled_rounded, color: AppColors.cautionGold, size: 30),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ücretsiz: 3 Reklam İzle → 3 Saat Pro',
                            style: TextStyle(color: textPrimary, fontWeight: FontWeight.w800, fontSize: 14),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            dailyPassesUsed >= dailyPassesLimit
                                ? 'Bugünkü $dailyPassesUsed/$dailyPassesLimit reklamlı Pro hakkınızı doldurdunuz.'
                                : 'Günde 2 kez 3 kısa reklamla 23.933+ tarif ve reklamsız erişim açılır (Bugün: $dailyPassesUsed/$dailyPassesLimit).',
                            style: TextStyle(color: textSecondary, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    isLoading
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.chevron_right_rounded),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (int i = 0; i < 3; i++)
                      Expanded(
                        child: Container(
                          margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                          height: 7,
                          decoration: BoxDecoration(
                            color: i < adProgress
                                ? AppColors.primaryEmerald
                                : textSecondary.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    const SizedBox(width: 10),
                    Text(
                      '$adProgress / 3',
                      style: const TextStyle(color: AppColors.primaryEmerald, fontWeight: FontWeight.w800, fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: isLoading ? null : onWatchQuickAd,
            style: OutlinedButton.styleFrom(
              foregroundColor: context.accentPrimary,
              backgroundColor: context.pastelSageTint,
              side: BorderSide.none,
              padding: const EdgeInsets.symmetric(vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
            ),
            icon: const Icon(Icons.bolt_rounded, size: 17),
            label: const Text(
              '1 Kısa Reklam İzle → +30 Dk Reklamsız',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    );
  }
}

/// Crowdsource contribution card awarding +24h ad-free on every 5th submission.
class PaywallCrowdsourceCard extends StatelessWidget {
  final int totalContributions;
  final VoidCallback onTap;

  const PaywallCrowdsourceCard({
    super.key,
    required this.totalContributions,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: context.cardBorderColor),
        ),
        child: Row(
          children: [
            const Icon(Icons.document_scanner_rounded, color: AppColors.primaryEmerald, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Eksik Ürün Etiketi Çek (5 üründe +24 Saat Pro • ${totalContributions % 5}/5)',
                style: TextStyle(color: context.textPrimaryColor, fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: context.textSecondaryColor),
          ],
        ),
      ),
    );
  }
}
