import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../settings/presentation/privacy_policy_dialog.dart';
import '../../domain/kilerce_pro_models.dart';

/// Subscription tier selector and primary purchase CTA on [PaywallScreen].
class PaywallPlanTierList extends StatelessWidget {
  final KilercePlanTier selectedTier;
  final Map<KilercePlanTier, String> planPrices;
  final bool isLoading;
  final ValueChanged<KilercePlanTier> onSelectTier;
  final VoidCallback onPurchase;

  const PaywallPlanTierList({
    super.key,
    required this.selectedTier,
    required this.planPrices,
    required this.isLoading,
    required this.onSelectTier,
    required this.onPurchase,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final textPrimary = context.textPrimaryColor;
    final textSecondary = context.textSecondaryColor;
    final borderColor = context.cardBorderColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Kilerce Pro Paketleri',
          style: TextStyle(color: textPrimary, fontSize: 14.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        ...KilercePlanTier.values.map((tier) {
          final selected = selectedTier == tier;
          final price = planPrices[tier] ?? tier.fallbackPrice;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              onTap: () => onSelectTier(tier),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primaryEmerald.withValues(alpha: 0.12)
                      : (isDark ? AppColors.amoledSurface : Colors.white),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected ? AppColors.primaryEmerald : borderColor,
                    width: selected ? 1.6 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                      color: selected ? AppColors.primaryEmerald : textSecondary,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                tier.title,
                                style: TextStyle(color: textPrimary, fontWeight: FontWeight.w800, fontSize: 13.5),
                              ),
                              if (tier.isPopular)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryEmerald,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    'EN AVANTAJLI',
                                    style: TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w800),
                                  ),
                                ),
                            ],
                          ),
                          Text(tier.subtitle, style: TextStyle(color: textSecondary, fontSize: 11)),
                        ],
                      ),
                    ),
                    Text(
                      price,
                      style: TextStyle(
                        color: selected ? AppColors.primaryEmerald : textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 6),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: isLoading ? null : onPurchase,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryEmerald,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: Text(
              '${selectedTier.title} Başlat (${planPrices[selectedTier] ?? selectedTier.fallbackPrice})',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            ),
          ),
        ),
      ],
    );
  }
}

/// Restore purchases, platform-compliant promo option, Privacy/Terms link, and auto-renewal notice.
class PaywallFooterLegalSection extends StatelessWidget {
  final bool isLoading;
  final bool showPromoCode;
  final VoidCallback onRestorePurchases;
  final VoidCallback onOpenPromoModal;
  final VoidCallback onClose;

  const PaywallFooterLegalSection({
    super.key,
    required this.isLoading,
    required this.showPromoCode,
    required this.onRestorePurchases,
    required this.onOpenPromoModal,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final textSecondary = context.textSecondaryColor;

    return Column(
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            TextButton.icon(
              onPressed: isLoading ? null : onRestorePurchases,
              icon: Icon(Icons.restore_rounded, size: 16, color: textSecondary),
              label: Text('Satın Alımları Geri Yükle', style: TextStyle(color: textSecondary, fontSize: 12)),
            ),
            if (showPromoCode)
              TextButton.icon(
                onPressed: onOpenPromoModal,
                icon: Icon(Icons.vpn_key_outlined, size: 16, color: textSecondary),
                label: Text('Promosyon / Tester Kodu', style: TextStyle(color: textSecondary, fontSize: 12)),
              ),
          ],
        ),
        TextButton(
          onPressed: () => PrivacyPolicyDialog.show(context),
          style: TextButton.styleFrom(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          ),
          child: Text(
            'Gizlilik Politikası & Kullanım Koşulları',
            style: TextStyle(
              color: context.accentPrimary,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Abonelikler, cari dönem bitiminden en az 24 saat önce iptal edilmediği sürece otomatik yenilenir; mağaza hesap ayarlarından yönetilebilir.',
          textAlign: TextAlign.center,
          style: TextStyle(color: textSecondary.withValues(alpha: 0.85), fontSize: 10.5, height: 1.35),
        ),
        const SizedBox(height: 6),
        SizedBox(
          width: double.infinity,
          child: TextButton(
            onPressed: onClose,
            child: Text(
              'Şimdilik Kapat',
              style: TextStyle(color: textSecondary, fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
        ),
      ],
    );
  }
}
