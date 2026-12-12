import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../monetization/domain/admob_ad_service.dart';
import '../../../monetization/domain/subscription_service.dart';
import '../../../monetization/presentation/paywall_screen.dart';

/// Non-intrusive inline banner ad shown on RecipeDetailScreen for free users.
class RecipeDetailBannerAd extends StatefulWidget {
  const RecipeDetailBannerAd({super.key});

  @override
  State<RecipeDetailBannerAd> createState() => _RecipeDetailBannerAdState();
}

class _RecipeDetailBannerAdState extends State<RecipeDetailBannerAd> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    unawaited(_initBanner());
  }

  Future<void> _initBanner() async {
    try {
      final bool isAdFree = await SubscriptionService.instance.isAdFree();
      if (isAdFree || !mounted) return;
      final bool ready = await AdMobAdService.instance.ensureReadyForBanner();
      if (!ready || !mounted) return;

      final ad = BannerAd(
        adUnitId: SubscriptionService.bannerAdUnitId,
        size: AdSize.banner,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (loadedAd) {
            if (!mounted) {
              loadedAd.dispose();
              return;
            }
            setState(() {
              _bannerAd = loadedAd as BannerAd;
              _isLoaded = true;
            });
          },
          onAdFailedToLoad: (failedAd, error) {
            debugPrint('RecipeDetailBannerAd load error: ${error.message}');
            failedAd.dispose();
          },
        ),
      );
      _bannerAd = ad;
      await ad.load();
    } catch (e) {
      debugPrint('RecipeDetailBannerAd init skipped: $e');
    }
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    _bannerAd = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BannerAd? ad = _bannerAd;
    if (!_isLoaded || ad == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.cardBorderColor),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Text(
                'Sponsorlu',
                style: TextStyle(
                  color: context.textSecondaryColor,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              InkWell(
                onTap: () => PaywallScreen.show(context),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Text(
                    'Reklamsız → Pro',
                    style: TextStyle(
                      color: context.accentPrimary,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: ad.size.width.toDouble(),
            height: ad.size.height.toDouble(),
            child: AdWidget(ad: ad),
          ),
        ],
      ),
    );
  }
}
