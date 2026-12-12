import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/kilerce_pro_models.dart';
import '../domain/subscription_service.dart';
import 'widgets/paywall_plan_and_legal_section.dart';
import 'widgets/paywall_reward_and_hero_cards.dart';

/// Kilerce Pro paywall, rewarded ad passes (3 ads -> 3h Pro / 1 ad -> +30 min), and legal disclosures.
class PaywallScreen extends StatefulWidget {
  final VoidCallback? onScanGranted;
  final String? reasonMessage;
  final KilerceEntitlementSnapshot? initialEntitlement;

  const PaywallScreen({
    super.key,
    this.onScanGranted,
    this.reasonMessage,
    this.initialEntitlement,
  });

  static Future<bool?> show(
    BuildContext context, {
    VoidCallback? onScanGranted,
    String? reasonMessage,
    KilerceEntitlementSnapshot? initialEntitlement,
  }) {
    return Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PaywallScreen(
          onScanGranted: onScanGranted,
          reasonMessage: reasonMessage,
          initialEntitlement: initialEntitlement,
        ),
      ),
    );
  }

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  final TextEditingController _promoController = TextEditingController();
  bool _isLoading = false;
  bool _isCurrentlyAdFree = false;
  Duration _remainingDuration = Duration.zero;
  int _totalContributions = 0;
  int _adProgress = 0;
  int _dailyPassesUsed = 0;
  KilercePlanTier _selectedTier = KilercePlanTier.yearly;
  Map<KilercePlanTier, String> _planPrices = {
    for (final t in KilercePlanTier.values) t: t.fallbackPrice,
  };
  VolunteerBadgeInfo _badgeInfo = VolunteerBadgeInfo(
    rank: VolunteerDetectiveRank.novice,
    title: 'Gıda Gönüllüsü',
    emoji: '🌱',
    totalContributions: 0,
  );

  @override
  void initState() {
    super.initState();
    final initial = widget.initialEntitlement;
    if (initial != null) {
      _isCurrentlyAdFree = initial.isPro;
      _remainingDuration = initial.remainingProDuration();
      _adProgress = initial.adProgress;
      _dailyPassesUsed = initial.dailyRewardPassesUsed;
    }
    _loadStatus();
    SubscriptionService.instance.loadRewardedAd();
  }

  @override
  void dispose() {
    _promoController.dispose();
    super.dispose();
  }

  Future<void> _loadStatus() async {
    final service = SubscriptionService.instance;
    final adFree = await service.isAdFree();
    final remaining = await service.getRemainingAdFreeDuration();
    final contributions = await service.getTotalContributions();
    final badge = await service.getVolunteerBadge();
    final progress = await service.getRewardAdProgress();
    final passesUsed = await service.getDailyRewardPassesUsed();
    final prices = await service.getLocalizedPlanPrices();
    if (!mounted) return;
    setState(() {
      _isCurrentlyAdFree = adFree;
      _remainingDuration = remaining;
      _totalContributions = contributions;
      _badgeInfo = badge;
      _adProgress = progress;
      _dailyPassesUsed = passesUsed;
      _planPrices = prices;
    });
    final cloudSnap = await service.syncCloudEntitlement();
    if (!mounted) return;
    final updatedAdFree = await service.isAdFree();
    final updatedRemaining = await service.getRemainingAdFreeDuration();
    if (!mounted) return;
    setState(() {
      _isCurrentlyAdFree = updatedAdFree || cloudSnap.isPro;
      _remainingDuration = updatedRemaining;
      _adProgress = cloudSnap.adProgress;
      _dailyPassesUsed = cloudSnap.dailyRewardPassesUsed;
    });
  }

  String _formatDuration(Duration d) {
    if (d.inDays > 30) return 'Ömür Boyu / Pro Aktif';
    if (d.inDays > 0) return '${d.inDays} Gün ${d.inHours % 24} Saat';
    if (d.inHours > 0) return '${d.inHours} Saat ${d.inMinutes % 60} Dk';
    if (d.inMinutes > 0) return '${d.inMinutes} Dakika';
    return 'Ücretsiz Plan';
  }

  Future<void> _watchThreeAds() async {
    if (_dailyPassesUsed >= SubscriptionService.maxDailyRewardPasses) {
      _showFeedback(
        'Bugünkü ${SubscriptionService.maxDailyRewardPasses} adet reklamlı Pro hakkınızı kullandınız. Yarın yenilenir veya Pro alabilirsiniz.',
        isSuccess: false,
      );
      return;
    }
    setState(() => _isLoading = true);
    bool completed = false;
    final shown = await SubscriptionService.instance.showRewardedAd(
      onRewardGranted: () => completed = true,
    );
    if (!mounted) return;
    if (!shown) {
      setState(() => _isLoading = false);
      _showFeedback('Reklam henüz yüklenemedi. Birkaç saniye sonra tekrar deneyin.', isSuccess: false);
      return;
    }
    if (!completed) {
      setState(() => _isLoading = false);
      _showFeedback('Ödül için reklamın sonuna kadar izlenmesi gerekir.', isSuccess: false);
      return;
    }
    final res = await SubscriptionService.instance.recordRewardedAdStep();
    await _loadStatus();
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (res.unlockedPro3h) {
      _showFeedback('Tebrikler! 3 reklam tamamlandı ve 3 Saatlik Kilerce Pro aktifleşti!', isSuccess: true);
      widget.onScanGranted?.call();
      Navigator.of(context).pop(true);
    } else if (res.dailyLimitReached) {
      _showFeedback('Bugünkü ücretsiz 3 saatlik Pro limitine ulaştınız.', isSuccess: false);
    } else {
      final rem = res.required - res.progress;
      _showFeedback('${res.progress}/${res.required} reklam tamamlandı! 3 Saatlik Pro için $rem reklam daha kaldı.', isSuccess: true);
    }
  }

  Future<void> _watchQuickAd() async {
    setState(() => _isLoading = true);
    bool completed = false;
    final shown = await SubscriptionService.instance.showRewardedAd(
      onRewardGranted: () => completed = true,
    );
    if (!mounted) return;
    if (!shown) {
      setState(() => _isLoading = false);
      _showFeedback('Reklam henüz yüklenemedi. Birkaç saniye sonra tekrar deneyin.', isSuccess: false);
      return;
    }
    if (!completed) {
      setState(() => _isLoading = false);
      _showFeedback('Ödül için kısa reklamın bitmesini bekleyin.', isSuccess: false);
      return;
    }
    await SubscriptionService.instance.grantQuickAdFreeMinutes(30);
    await _loadStatus();
    if (!mounted) return;
    setState(() => _isLoading = false);
    _showFeedback('+30 dakika reklamsız mutfak modu aktif!', isSuccess: true);
    widget.onScanGranted?.call();
    Navigator.of(context).pop(true);
  }

  Future<void> _purchase(KilercePlanTier tier) async {
    setState(() => _isLoading = true);
    final result = await SubscriptionService.instance.purchaseProTier(tier);
    await _loadStatus();
    if (!mounted) return;
    setState(() => _isLoading = false);
    _showFeedback(result.message, isSuccess: result.success);
    if (result.success) {
      widget.onScanGranted?.call();
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _restorePurchases() async {
    setState(() => _isLoading = true);
    final result = await SubscriptionService.instance.restoreProPurchases();
    await _loadStatus();
    if (!mounted) return;
    setState(() => _isLoading = false);
    _showFeedback(result.message, isSuccess: result.success);
    if (result.success) {
      widget.onScanGranted?.call();
      Navigator.of(context).pop(true);
    }
  }

  void _openPromoModal() {
    _promoController.clear();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(modalCtx).bottom),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: context.surfaceColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Promosyon veya Tester Kodu', style: TextStyle(color: context.textPrimaryColor, fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 10),
              TextField(
                controller: _promoController,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(hintText: 'Örn: KILERCE2026', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () async {
                  final res = await SubscriptionService.instance.redeemPromoCode(_promoController.text);
                  if (!modalCtx.mounted) return;
                  Navigator.of(modalCtx).pop();
                  await _loadStatus();
                  if (mounted) _showFeedback(res.message, isSuccess: res.status == PromoCodeStatus.success);
                },
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryEmerald, foregroundColor: Colors.white),
                child: const Text('Kodu Uygula'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showFeedback(String message, {required bool isSuccess}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isSuccess ? AppColors.primaryEmerald : AppColors.dangerRed,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.surfaceColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  icon: Icon(Icons.close_rounded, color: context.textSecondaryColor),
                  tooltip: 'Kapat',
                ),
              ),
              PaywallHeroStatusCard(
                reasonMessage: widget.reasonMessage,
                isCurrentlyAdFree: _isCurrentlyAdFree,
                formattedDuration: _formatDuration(_remainingDuration),
                badgeInfo: _badgeInfo,
              ),
              const SizedBox(height: 16),
              PaywallRewardAdCard(
                isLoading: _isLoading,
                adProgress: _adProgress,
                dailyPassesUsed: _dailyPassesUsed,
                dailyPassesLimit: SubscriptionService.maxDailyRewardPasses,
                onWatchThreeAds: _watchThreeAds,
                onWatchQuickAd: _watchQuickAd,
              ),
              const SizedBox(height: 14),
              PaywallCrowdsourceCard(
                totalContributions: _totalContributions,
                onTap: () => Navigator.of(context).pop(false),
              ),
              const SizedBox(height: 18),
              PaywallPlanTierList(
                selectedTier: _selectedTier,
                planPrices: _planPrices,
                isLoading: _isLoading,
                onSelectTier: (tier) => setState(() => _selectedTier = tier),
                onPurchase: () => _purchase(_selectedTier),
              ),
              const SizedBox(height: 10),
              PaywallFooterLegalSection(
                isLoading: _isLoading,
                showPromoCode: SubscriptionService.isPromoCodeUiEnabled,
                onRestorePurchases: _restorePurchases,
                onOpenPromoModal: _openPromoModal,
                onClose: () => Navigator.of(context).pop(false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
